import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/network/api_exception.dart';
import '../../../shared/geo/geo_utils.dart';
import '../../../shared/logging/app_logger.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../today_jobs/domain/entities/job_status.dart';
import '../../today_jobs/domain/repositories/jobs_repository.dart';
import '../../today_jobs/domain/state_machine/job_action.dart';
import '../../today_jobs/domain/state_machine/job_state_machine.dart';
import '../../today_jobs/domain/usecases/active_jobs.dart';
import '../domain/entities/device_position.dart';
import '../domain/repositories/position_source.dart';
import 'arrival_event.dart';
import 'arrival_state.dart';

/// P06 到店确认：客户端 ≤100m 复核（服务端二次校验见 api-contract），
/// 提交携带到达时刻的 GPS；可再取消回退 enRoute。
class ArrivalBloc extends Bloc<ArrivalEvent, ArrivalState> {
  ArrivalBloc({
    required Job job,
    required JobsRepository jobsRepository,
    PositionSource? positionSource,
    AppLogger? logger,
  }) : _repo = jobsRepository,
       _positionSource = positionSource,
       _logger = logger ?? const DevAppLogger(),
       _job = job,
       super(ArrivalReady(job)) {
    on<ArrivalConfirmRequested>(_onConfirm, transformer: droppable());
    on<ArrivalCancelRequested>(_onCancel, transformer: droppable());
    on<ArrivalBlockedDismissed>(_onBlockedDismissed);
  }

  static const fenceRadiusM = 100.0;

  final JobsRepository _repo;
  final PositionSource? _positionSource;
  final AppLogger _logger;

  Job _job;

  Future<void> _onConfirm(
    ArrivalConfirmRequested event,
    Emitter<ArrivalState> emit,
  ) async {
    if (!_guard(JobAction.arrive)) return;
    // 「一人一单」预检独立成 Checking 态（对齐 JobDetailBloc）：
    // 预检耗时不再计入 Submitting，UI 可区分「校验中」与「提交中」。
    // 事件未带定位时（免围栏降级）也在此态里现取，按钮转圈可见。
    emit(ArrivalChecking(_job));
    try {
      final position = event.position ?? await _tryPosition();
      // 门店坐标由页面进入时经 /shops/{code}/location 补齐（§7.2.1）；
      // 无坐标可校验时跳过围栏判定，仅记录到场位置（服务端同样只记录不校验）
      final hasShopCoords = _job.shopLat != null && _job.shopLng != null;
      if (!hasShopCoords) {
        _logger.info('arrival.no_shop_coords', {'jobId': _job.jobId});
      }
      final distance = hasShopCoords && position != null
          ? GeoUtils.haversineMeters(
              position.lat,
              position.lng,
              _job.shopLat!,
              _job.shopLng!,
            )
          : null;
      if (distance != null && !(distance <= fenceRadiusM)) {
        // TODO(location): debug 包临时放行围栏外到场（服务端围栏也已临时关闭），
        // 便于模拟器/无定位环境联调；release 包仍会拒绝。恢复时删掉 kDebugMode 分支。
        if (!kDebugMode) {
          _logger.warn('arrival.out_of_fence', {
            'jobId': _job.jobId,
            'distanceM': distance.round(),
          });
          // 二次校验拦截也要给 UI 反馈，不能静默吞掉。
          emit(ArrivalFailure(_job, const Failure(FailureCode.geofenceReject)));
          return;
        }
        _logger.warn('arrival.out_of_fence_debug_allowed', {
          'jobId': _job.jobId,
          'distanceM': distance.round(),
        });
      }
      // 到场这一刻拉最新列表，他单在途即硬拦
      // （服务端暂无此约束，这里是防呆第一道）
      final active = findActiveJobs(
        await _repo.fetchTodayJobs(),
        excludingJobId: _job.jobId,
      );
      if (active.isNotEmpty) {
        _logger.warn('arrival.blocked_active_job', {
          'jobId': _job.jobId,
          'active': active.map((j) => j.jobId).toList(),
        });
        emit(ArrivalBlocked(_job, active));
        return;
      }
      emit(ArrivalSubmitting(_job));
      // 「我現在過去」非強制（PRD 3.3）：pending 直达到场时客户端
      // 组合两步——服务端契约无 PENDING→ON_SITE 边，先补 depart
      // （departedAt≈arrivedAt）；depart 成功而 arrive 失败则落 enRoute，可重试
      if (_job.myStatus == JobStatus.pending) {
        // 直达場的出发坐标≈到场坐标（同一时刻同一位置）
        await _repo.depart(
          _job.jobId,
          lat: position?.lat,
          lng: position?.lng,
        );
        _job = _job.copyWith(
          myStatus: JobStateMachine.next(_job.myStatus, JobAction.depart),
        );
      }
      await _repo.arrive(
        _job.jobId,
        lat: position?.lat,
        lng: position?.lng,
      );
      _job = _job.copyWith(
        myStatus: JobStateMachine.next(_job.myStatus, JobAction.arrive),
      );
      _logger.info('arrival.confirmed', {'jobId': _job.jobId});
      emit(ArrivalConfirmed(_job));
    } catch (e, st) {
      _logger.error('arrival.failed', {'jobId': _job.jobId}, e, st);
      emit(ArrivalFailure(_job, _failureOf(e)));
    }
  }

  Future<void> _onCancel(
    ArrivalCancelRequested event,
    Emitter<ArrivalState> emit,
  ) async {
    if (!_guard(JobAction.cancelArrive)) return;
    emit(ArrivalSubmitting(_job));
    try {
      await _repo.cancelArrive(_job.jobId);
      _job = _job.copyWith(
        myStatus: JobStateMachine.next(_job.myStatus, JobAction.cancelArrive),
      );
      _logger.info('arrival.cancelled', {'jobId': _job.jobId});
      emit(ArrivalReady(_job));
    } catch (e, st) {
      _logger.error('arrival.cancel_failed', {'jobId': _job.jobId}, e, st);
      emit(ArrivalFailure(_job, _failureOf(e)));
    }
  }

  void _onBlockedDismissed(
    ArrivalBlockedDismissed event,
    Emitter<ArrivalState> emit,
  ) {
    if (state is ArrivalBlocked) emit(ArrivalReady(_job));
  }

  /// 免围栏模式下现取到场定位：lastKnown 秒回 → current() 5s 封顶。
  /// current() 内部三路超时（8+8+15s）在 GPS 死机上太磨人，
  /// 外层 5s 兜底让它快速落到「无坐标也到场」的降级路径。
  Future<DevicePosition?> _tryPosition() async {
    final source = _positionSource;
    if (source == null) return null;
    try {
      final known = await source.lastKnown();
      if (known != null) return known;
      return await source.current().timeout(const Duration(seconds: 5));
    } on Object {
      return null;
    }
  }

  Failure _failureOf(Object error) =>
      error is ApiException ? error.failure : const Failure(FailureCode.unknown);

  bool _guard(JobAction action) {
    if (JobStateMachine.can(_job.myStatus, action)) return true;
    _logger.warn('arrival.illegal_transition', {
      'jobId': _job.jobId,
      'status': _job.myStatus.name,
      'action': action.name,
    });
    return false;
  }
}
