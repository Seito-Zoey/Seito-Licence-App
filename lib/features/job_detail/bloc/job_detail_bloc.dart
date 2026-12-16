import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/network/api_exception.dart';
import '../../../shared/logging/app_logger.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../today_jobs/domain/repositories/jobs_repository.dart';
import '../../today_jobs/domain/state_machine/job_action.dart';
import '../../today_jobs/domain/state_machine/job_state_machine.dart';
import '../domain/usecases/upcoming_bookings.dart';
import 'job_detail_event.dart';
import 'job_detail_state.dart';

/// P05 详情页流转：depart 前先跑 1h 预订冲突检测；
/// 状态迁移一律过 JobStateMachine，非法迁移记日志拒绝。
class JobDetailBloc extends Bloc<JobDetailEvent, JobDetailState> {
  JobDetailBloc({
    required Job job,
    required JobsRepository jobsRepository,
    AppLogger? logger,
    DateTime Function()? now,
  }) : _repo = jobsRepository,
       _logger = logger ?? const DevAppLogger(),
       _now = now ?? DateTime.now,
       _job = job,
       super(JobDetailReady(job)) {
    on<JobDetailDepartRequested>(_onDepartRequested);
    on<JobDetailDepartConfirmed>(_onDepartConfirmed, transformer: droppable());
    on<JobDetailDepartDismissed>(_onDismissed);
    on<JobDetailDepartCancelRequested>(
      _onCancelDepart,
      transformer: droppable(),
    );
  }

  final JobsRepository _repo;
  final AppLogger _logger;
  final DateTime Function() _now;

  Job _job;

  Future<void> _onDepartRequested(
    JobDetailDepartRequested event,
    Emitter<JobDetailState> emit,
  ) async {
    if (!_guard(JobAction.depart)) return;
    emit(JobDetailChecking(_job));
    try {
      final jobs = await _repo.fetchTodayJobs();
      final conflicts = findUpcomingBookings(
        jobs,
        excludingJobId: _job.jobId,
        now: _now(),
      );
      emit(JobDetailConfirming(_job, conflicts));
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
      await _repo.depart(_job.jobId);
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
    if (state is JobDetailConfirming) emit(JobDetailReady(_job));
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
}
