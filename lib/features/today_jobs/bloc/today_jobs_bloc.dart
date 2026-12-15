import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../domain/entities/job.dart';
import '../domain/entities/job_stats.dart';
import '../domain/repositories/jobs_repository.dart';
import 'today_jobs_event.dart';
import 'today_jobs_state.dart';

/// 今日 Call 列表：订阅工单流（响应式），同步按钮 droppable。
/// 工单增删改/转派由 repository 流推进来（推送→repository→本地库→stream），
/// Bloc 不直接接触推送回调（架构 §1.2）。
class TodayJobsBloc extends Bloc<TodayJobsEvent, TodayJobsState> {
  TodayJobsBloc({required JobsRepository jobsRepository, AppLogger? logger})
    : _repo = jobsRepository,
      _logger = logger ?? const DevAppLogger(),
      super(const TodayJobsInitial()) {
    on<TodayJobsStarted>(_onStarted);
    on<TodayJobsSyncRequested>(_onSync, transformer: droppable());
  }

  final JobsRepository _repo;
  final AppLogger _logger;
  StreamSubscription<List<Job>>? _jobsSub;

  Future<void> _onStarted(
    TodayJobsStarted event,
    Emitter<TodayJobsState> emit,
  ) async {
    emit(const TodayJobsLoadInProgress());
    await _jobsSub?.cancel();
    // 初始化后自动刷新一次；失败不阻塞列表（仍显示缓存/空态）
    unawaited(_autoRefresh());
    // emit.forEach 让 stream 每次推新值都落成 Success 状态
    return emit.forEach<List<Job>>(
      _repo.watchTodayJobs(),
      onData: (jobs) => TodayJobsLoadSuccess(
        jobs: jobs,
        stats: JobStats.of(jobs),
        syncedAt: DateTime.now(),
      ),
      onError: (e, st) {
        _logger.error('today_jobs.watch_failed', {}, e, st);
        return const TodayJobsLoadFailure(Failure(FailureCode.network));
      },
    );
  }

  Future<void> _autoRefresh() async {
    try {
      await _repo.refresh();
    } on Object catch (e) {
      _logger.warn('today_jobs.auto_refresh_failed', {'error': '$e'});
    }
  }

  Future<void> _onSync(
    TodayJobsSyncRequested event,
    Emitter<TodayJobsState> emit,
  ) async {
    final current = state;
    if (current is! TodayJobsLoadSuccess || current.isSyncing) return;
    emit(current.copyWith(isSyncing: true));
    _logger.info('today_jobs.sync_requested');
    await _repo.refresh();
    if (emit.isDone) return;
    emit(current.copyWith(isSyncing: false, syncedAt: DateTime.now()));
  }

  @override
  Future<void> close() {
    _jobsSub?.cancel();
    return super.close();
  }
}
