import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/network/api_exception.dart';
import '../../../shared/geo/geo_utils.dart';
import '../../../shared/logging/app_logger.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../today_jobs/domain/repositories/jobs_repository.dart';
import '../../today_jobs/domain/state_machine/job_action.dart';
import '../../today_jobs/domain/state_machine/job_state_machine.dart';
import 'arrival_event.dart';
import 'arrival_state.dart';

/// P06 到店确认：客户端 ≤100m 复核（服务端二次校验见 api-contract），
/// 提交携带到达时刻的 GPS；可再取消回退 enRoute。
class ArrivalBloc extends Bloc<ArrivalEvent, ArrivalState> {
  ArrivalBloc({
    required Job job,
    required JobsRepository jobsRepository,
    AppLogger? logger,
  }) : _repo = jobsRepository,
       _logger = logger ?? const DevAppLogger(),
       _job = job,
       super(ArrivalReady(job)) {
    on<ArrivalConfirmRequested>(_onConfirm, transformer: droppable());
    on<ArrivalCancelRequested>(_onCancel, transformer: droppable());
  }

  static const fenceRadiusM = 100.0;

  final JobsRepository _repo;
  final AppLogger _logger;

  Job _job;

  Future<void> _onConfirm(
    ArrivalConfirmRequested event,
    Emitter<ArrivalState> emit,
  ) async {
    if (!_guard(JobAction.arrive)) return;
    final distance = GeoUtils.haversineMeters(
      event.position.lat,
      event.position.lng,
      _job.shopLat ?? double.nan,
      _job.shopLng ?? double.nan,
    );
    if (!(distance <= fenceRadiusM)) {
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
    emit(ArrivalSubmitting(_job));
    try {
      await _repo.arrive(
        _job.jobId,
        lat: event.position.lat,
        lng: event.position.lng,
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
