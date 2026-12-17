import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/network/api_exception.dart';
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
    on<TodayJobsSyncFailed>(_onSyncFailed);
  }

  final JobsRepository _repo;
  final AppLogger _logger;
  StreamSubscription<List<Job>>? _jobsSub;

  /// 最近一次同步失败：避免「失败后到来的空快照」把错误态覆盖成成功态
  Failure? _lastFailure;

  Future<void> _onStarted(
    TodayJobsStarted event,
    Emitter<TodayJobsState> emit,
  ) async {
    emit(const TodayJobsLoadInProgress());
    // 重试场景：清掉上一次的失败，否则空缓存快照会瞬间把页面打回错误态
    // （Loading 一闪而过，看起来像「重试没反应」）。
    _lastFailure = null;
    await _jobsSub?.cancel();
    // 初始化后自动刷新一次；失败不阻塞列表（仍显示缓存/空态）
    unawaited(_autoRefresh());
    // emit.forEach 让 stream 每次推新值都落成 Success 状态
    return emit.forEach<List<Job>>(
      _repo.watchTodayJobs(),
      onData: (jobs) {
        if (jobs.isEmpty && _lastFailure != null) {
          return TodayJobsLoadFailure(_lastFailure!);
        }
        if (jobs.isNotEmpty) _lastFailure = null;
        return TodayJobsLoadSuccess(
          jobs: jobs,
          stats: JobStats.of(jobs),
          syncedAt: DateTime.now(),
        );
      },
      onError: (e, st) {
        _logger.error('today_jobs.watch_failed', {}, e, st);
        return const TodayJobsLoadFailure(Failure(FailureCode.network));
      },
    );
  }

  Future<void> _autoRefresh() async {
    try {
      await _repo.refresh();
      _lastFailure = null;
    } on Object catch (e) {
      _logger.warn('today_jobs.auto_refresh_failed', {'error': '$e'});
      add(TodayJobsSyncFailed(_failureOf(e)));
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
    try {
      await _repo.refresh();
      _lastFailure = null;
      if (emit.isDone) return;
      emit(
        current.copyWith(
          isSyncing: false,
          syncedAt: DateTime.now(),
          clearFailure: true,
        ),
      );
    } on Object catch (e, st) {
      _logger.error('today_jobs.sync_failed', {}, e, st);
      if (emit.isDone) return;
      emit(current.copyWith(isSyncing: false, failure: _failureOf(e)));
    }
  }

  /// 自动刷新失败（初始化时后端不可达等）：列表为空就整页错误态，否则保留列表 + 提示
  Future<void> _onSyncFailed(
    TodayJobsSyncFailed event,
    Emitter<TodayJobsState> emit,
  ) async {
    _lastFailure = event.failure;
    final current = state;
    if (current is TodayJobsLoadSuccess) {
      emit(
        current.jobs.isEmpty
            ? TodayJobsLoadFailure(event.failure)
            : current.copyWith(isSyncing: false, failure: event.failure),
      );
      return;
    }
    // 首次加载还没拿到缓存就失败：直接整页错误态，避免停在「空列表」
    if (current is! TodayJobsLoadFailure) {
      emit(TodayJobsLoadFailure(event.failure));
    }
  }

  Failure _failureOf(Object error) =>
      error is ApiException ? error.failure : const Failure(FailureCode.unknown);

  @override
  Future<void> close() {
    _jobsSub?.cancel();
    return super.close();
  }
}
