import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../../../shared/network/api_exception.dart';
import '../../repair/domain/repositories/draft_store.dart';
import '../../shop/domain/entities/repair_record.dart';
import '../../shop/domain/repositories/completed_records_store.dart';
import '../../today_jobs/domain/entities/job.dart';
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
    required this.job,
    required JobsRepository jobsRepository,
    required DraftStore draftStore,
    required CompletedRecordsStore recordsStore,
    AppLogger? logger,
  }) : _jobs = jobsRepository,
       _drafts = draftStore,
       _records = recordsStore,
       _logger = logger ?? const DevAppLogger(),
       super(const SubmitIdle()) {
    on<SubmitRequested>(_onSubmit, transformer: droppable());
  }

  final Job job;
  final JobsRepository _jobs;
  final DraftStore _drafts;
  final CompletedRecordsStore _records;
  final AppLogger _logger;

  Future<void> _onSubmit(
    SubmitRequested event,
    Emitter<SubmitState> emit,
  ) async {
    emit(const SubmitInFlight());
    try {
      // 完工走 staff-status COMPLETED；TODO(sync): signature/draft
      // payload 上传仍待 record.submit / uploads 端点
      await _jobs.submit(job.jobId);
      // 服务端 records 端点未落地：把已提交草稿转成本地维修记录，
      // P08/P09/P11 记录页即可看到这张单（SR 正式单号由服务端生成后替换）。
      final draft = await _drafts.load(job.jobId);
      if (draft != null) {
        _records.addAll(
          job.shopCode ?? job.jobId,
          [
            for (final hw in draft.hardwares)
              RepairRecord(
                recordId: 'local-${job.jobId}-${hw.localId}',
                recordNo: 'SR-${job.jobNo}',
                repairAt: draft.startedAt ?? DateTime.now(),
                summary: hw.problem ?? hw.name,
                hardwareName: hw.name,
                modelNo: hw.modelNo,
                sn: hw.sn,
                problem: hw.problem,
                problemSet: hw.problemSet,
                problemCause: hw.problemCause,
                solution: hw.solution,
                remark: hw.remark,
              ),
          ],
        );
      }
      await _drafts.clear(job.jobId);
      _logger.info('sign.submitted', {'jobId': job.jobId});
      emit(const SubmitSuccess());
    } catch (e, st) {
      _logger.error('sign.submit_failed', {'jobId': job.jobId}, e, st);
      emit(
        SubmitFailed(
          e is ApiException ? e.failure : const Failure(FailureCode.network),
        ),
      );
    }
  }
}
