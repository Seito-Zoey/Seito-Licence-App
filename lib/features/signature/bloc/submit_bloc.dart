import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../../repair/domain/repositories/draft_store.dart';
import '../../today_jobs/domain/repositories/jobs_repository.dart';

sealed class SubmitEvent extends Equatable {
  const SubmitEvent();
  @override
  List<Object?> get props => const [];
}

/// 「提交」：≤100m 复核由 view 以 GeofenceCubit 把关；
/// 成功 → 工单 completed + 清草稿。
final class SubmitRequested extends SubmitEvent {
  const SubmitRequested({required this.signaturePath});

  final String signaturePath;

  @override
  List<Object?> get props => [signaturePath];
}

sealed class SubmitState extends Equatable {
  const SubmitState();
  @override
  List<Object?> get props => const [];
}

final class SubmitIdle extends SubmitState {
  const SubmitIdle();
}

final class SubmitInFlight extends SubmitState {
  const SubmitInFlight();
}

final class SubmitSuccess extends SubmitState {
  const SubmitSuccess();
}

final class SubmitFailed extends SubmitState {
  const SubmitFailed(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure];
}

/// P21 提交流：签名 PNG 已落盘（signaturePath）→ repo.submit →
/// DraftStore.clear（草稿生命周期终点）。droppable 防重复提交。
class SubmitBloc extends Bloc<SubmitEvent, SubmitState> {
  SubmitBloc({
    required this.jobId,
    required JobsRepository jobsRepository,
    required DraftStore draftStore,
    AppLogger? logger,
  }) : _jobs = jobsRepository,
       _drafts = draftStore,
       _logger = logger ?? const DevAppLogger(),
       super(const SubmitIdle()) {
    on<SubmitRequested>(_onSubmit, transformer: droppable());
  }

  final String jobId;
  final JobsRepository _jobs;
  final DraftStore _drafts;
  final AppLogger _logger;

  Future<void> _onSubmit(
    SubmitRequested event,
    Emitter<SubmitState> emit,
  ) async {
    emit(const SubmitInFlight());
    try {
      // TODO(sync): 上传 signature + draft payload 后由 outbox 记
      // job.submit op；fake 阶段直接走内存态迁移。
      await _jobs.submit(jobId);
      await _drafts.clear(jobId);
      _logger.info('sign.submitted', {'jobId': jobId});
      emit(const SubmitSuccess());
    } catch (e, st) {
      _logger.error('sign.submit_failed', {'jobId': jobId}, e, st);
      emit(const SubmitFailed(Failure(FailureCode.network)));
    }
  }
}
