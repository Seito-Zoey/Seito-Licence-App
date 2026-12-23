import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/network/api_exception.dart';
import '../../../shared/logging/app_logger.dart';
import '../../../shared/network/job_event_gateway.dart';
import '../../arrival/domain/entities/device_position.dart';
import '../../arrival/domain/repositories/position_source.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../today_jobs/domain/repositories/jobs_repository.dart';
import '../../today_jobs/domain/state_machine/job_action.dart';
import '../../today_jobs/domain/state_machine/job_state_machine.dart';
import '../../today_jobs/domain/usecases/active_jobs.dart';
import '../domain/usecases/upcoming_bookings.dart';
import 'job_detail_event.dart';
import 'job_detail_state.dart';

/// P05 详情页流转：depart 前先跑 1h 预订冲突检测；
/// 状态迁移一律过 JobStateMachine，非法迁移记日志拒绝。
/// 订阅 WS 事件修正快照：详情页数据是进入时的 extra，Web 端
/// 改内容/删单/转派期间本页不回流——updated 走 fetchJob 重拉，
/// deleted/转走 发 Removed 由 view 退出页面。
class JobDetailBloc extends Bloc<JobDetailEvent, JobDetailState> {
  JobDetailBloc({
    required Job job,
    required JobsRepository jobsRepository,
    JobEventSource? jobEvents,
    String? Function()? myStaffId,
    PositionSource? positionSource,
    AppLogger? logger,
    DateTime Function()? now,
  }) : _repo = jobsRepository,
       _myStaffId = myStaffId,
       _positionSource = positionSource,
       _logger = logger ?? const DevAppLogger(),
       _now = now ?? DateTime.now,
       _job = job,
       super(JobDetailReady(job)) {
    _eventSub = jobEvents?.events
        .where((e) => e.jobId == _job.jobId)
        .listen(
          (e) => add(
            JobDetailServerChanged(
              type: e.type,
              fromAssigneeId: e.fromAssigneeId,
              toAssigneeId: e.toAssigneeId,
            ),
          ),
        );
    on<JobDetailDepartRequested>(_onDepartRequested);
    on<JobDetailGoArrivalRequested>(_onGoArrivalRequested);
    on<JobDetailDepartConfirmed>(_onDepartConfirmed, transformer: droppable());
    on<JobDetailDepartDismissed>(_onDismissed);
    on<JobDetailDepartCancelRequested>(
      _onCancelDepart,
      transformer: droppable(),
    );
    on<JobDetailArriveCancelRequested>(
      _onCancelArrive,
      transformer: droppable(),
    );
    on<JobDetailServerChanged>(_onServerChanged);
  }

  final JobsRepository _repo;
  final String? Function()? _myStaffId;
  final PositionSource? _positionSource;
  final AppLogger _logger;
  final DateTime Function() _now;
  StreamSubscription<JobEvent>? _eventSub;

  Job _job;

  /// WS 事件修正详情页快照：
  /// - job.deleted / 转派离我 → Removed，view 弹提示后退出页面
  /// - job.updated（或归属不明的 reassigned）→ Ready 时静默重拉
  ///   GET /jobs/{jobNo}（事件只有 jobId，不带内容；列表是 OPEN 域
  ///   不能分辨被删/被关）；弹窗/提交中不打断，跳过本轮更新
  Future<void> _onServerChanged(
    JobDetailServerChanged event,
    Emitter<JobDetailState> emit,
  ) async {
    if (state is JobDetailRemoved) return;
    final me = _myStaffId?.call();
    if (event.type == 'job.deleted' ||
        (event.type == 'job.reassigned' &&
            me != null &&
            event.fromAssigneeId == me)) {
      _logger.info('job_detail.removed', {
        'jobId': _job.jobId,
        'type': event.type,
      });
      emit(
        JobDetailRemoved(
          _job,
          event.type == 'job.deleted'
              ? JobDetailRemovedReason.deleted
              : JobDetailRemovedReason.reassigned,
        ),
      );
      return;
    }
    if (state is! JobDetailReady) return;
    try {
      final job = await _repo.fetchJob(_job.jobId);
      if (job == null) {
        emit(JobDetailRemoved(_job, JobDetailRemovedReason.deleted));
        return;
      }
      _job = job;
      emit(JobDetailReady(_job));
    } catch (e, st) {
      // 重拉失败不算错误态：页面继续持有旧快照，下次事件/刷新再试
      _logger.error(
        'job_detail.refetch_failed',
        {'jobId': _job.jobId},
        e,
        st,
      );
    }
  }

  Future<void> _onDepartRequested(
    JobDetailDepartRequested event,
    Emitter<JobDetailState> emit,
  ) =>
      _precheckThenConfirm(JobAction.depart, emit);

  Future<void> _onGoArrivalRequested(
    JobDetailGoArrivalRequested event,
    Emitter<JobDetailState> emit,
  ) =>
      _precheckThenConfirm(JobAction.arrive, emit, forArrival: true);

  /// depart / goArrival 共用预检：在途单硬拦（先于 1h 预订软提醒；
  /// 服务端暂无此约束，这里是防呆第一道），过后进 Confirming。
  Future<void> _precheckThenConfirm(
    JobAction action,
    Emitter<JobDetailState> emit, {
    bool forArrival = false,
  }) async {
    if (!_guard(action)) return;
    emit(JobDetailChecking(_job));
    try {
      final jobs = await _repo.fetchTodayJobs();
      final active = findActiveJobs(jobs, excludingJobId: _job.jobId);
      if (active.isNotEmpty) {
        _logger.warn('job_detail.action_blocked', {
          'jobId': _job.jobId,
          'action': action.name,
          'active': active.map((j) => j.jobId).toList(),
        });
        emit(JobDetailBlocked(_job, active));
        return;
      }
      final conflicts = findUpcomingBookings(
        jobs,
        excludingJobId: _job.jobId,
        now: _now(),
      );
      emit(JobDetailConfirming(_job, conflicts, forArrival: forArrival));
    } catch (e, st) {
      _logger.error('job_detail.conflict_check_failed', {}, e, st);
      emit(JobDetailFailure(_job, _failureOf(e)));
    }
  }

  Future<void> _onDepartConfirmed(
    JobDetailDepartConfirmed event,
    Emitter<JobDetailState> emit,
  ) async {
    if (state is! JobDetailConfirming) return;
    if (!_guard(JobAction.depart)) return;
    emit(JobDetailSubmitting(_job));
    try {
      // 出发坐标随 PATCH 上送（后端预留字段）；定位失败降级为不带坐标，
      // 不阻断出发主流程
      final position = await _tryPosition();
      await _repo.depart(_job.jobId, lat: position?.lat, lng: position?.lng);
      _job = _job.copyWith(
        myStatus: JobStateMachine.next(_job.myStatus, JobAction.depart),
      );
      _logger.info('job_detail.departed', {'jobId': _job.jobId});
      emit(JobDetailReady(_job));
    } catch (e, st) {
      _logger.error('job_detail.depart_failed', {'jobId': _job.jobId}, e, st);
      emit(JobDetailFailure(_job, _failureOf(e)));
    }
  }

  void _onDismissed(
    JobDetailDepartDismissed event,
    Emitter<JobDetailState> emit,
  ) {
    if (state is JobDetailConfirming || state is JobDetailBlocked) {
      emit(JobDetailReady(_job));
    }
  }

  Future<void> _onCancelDepart(
    JobDetailDepartCancelRequested event,
    Emitter<JobDetailState> emit,
  ) async {
    if (!_guard(JobAction.cancelDepart)) return;
    emit(JobDetailSubmitting(_job));
    try {
      await _repo.cancelDepart(_job.jobId);
      _job = _job.copyWith(
        myStatus: JobStateMachine.next(_job.myStatus, JobAction.cancelDepart),
      );
      _logger.info('job_detail.depart_cancelled', {'jobId': _job.jobId});
      emit(JobDetailReady(_job));
    } catch (e, st) {
      _logger.error(
        'job_detail.cancel_depart_failed',
        {'jobId': _job.jobId},
        e,
        st,
      );
      emit(JobDetailFailure(_job, _failureOf(e)));
    }
  }

  Future<void> _onCancelArrive(
    JobDetailArriveCancelRequested event,
    Emitter<JobDetailState> emit,
  ) async {
    if (!_guard(JobAction.cancelArrive)) return;
    emit(JobDetailSubmitting(_job));
    try {
      await _repo.cancelArrive(_job.jobId);
      _job = _job.copyWith(
        myStatus: JobStateMachine.next(_job.myStatus, JobAction.cancelArrive),
      );
      _logger.info('job_detail.arrive_cancelled', {'jobId': _job.jobId});
      emit(JobDetailReady(_job));
    } catch (e, st) {
      _logger.error(
        'job_detail.cancel_arrive_failed',
        {'jobId': _job.jobId},
        e,
        st,
      );
      emit(JobDetailFailure(_job, _failureOf(e)));
    }
  }

  /// ApiException 带明确业务码（403101 围栏、403102 状态不允许…），不要一律当网络错误
  Failure _failureOf(Object error) =>
      error is ApiException ? error.failure : const Failure(FailureCode.unknown);

  bool _guard(JobAction action) {
    if (JobStateMachine.can(_job.myStatus, action)) return true;
    _logger.warn('job_detail.illegal_transition', {
      'jobId': _job.jobId,
      'status': _job.myStatus.name,
      'action': action.name,
    });
    return false;
  }

  /// 出发定位现取：lastKnown 秒回 → current() 5s 封顶。
  /// current() 内部三路超时（7+8+15s）在 GPS 死机上太久，
  /// 与 ArrivalBloc._tryPosition 同一策略——快速落到「无坐标也出发」。
  Future<DevicePosition?> _tryPosition() async {
    final source = _positionSource;
    if (source == null) return null;
    try {
      final known = await source.lastKnown();
      if (known != null) return known;
      return await source.current().timeout(const Duration(seconds: 5));
    } on Object catch (e) {
      _logger.warn('job_detail.depart_no_position', {
        'jobId': _job.jobId,
        'error': e.toString(),
      });
      return null;
    }
  }

  @override
  Future<void> close() {
    _eventSub?.cancel();
    return super.close();
  }
}
