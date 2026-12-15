import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../domain/entities/job.dart';
import '../domain/entities/job_stats.dart';

sealed class TodayJobsState extends Equatable {
  const TodayJobsState();

  @override
  List<Object?> get props => const [];
}

final class TodayJobsInitial extends TodayJobsState {
  const TodayJobsInitial();
}

final class TodayJobsLoadInProgress extends TodayJobsState {
  const TodayJobsLoadInProgress();
}

final class TodayJobsLoadFailure extends TodayJobsState {
  const TodayJobsLoadFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

final class TodayJobsLoadSuccess extends TodayJobsState {
  const TodayJobsLoadSuccess({
    required this.jobs,
    required this.stats,
    required this.syncedAt,
    this.isSyncing = false,
    this.pendingUploads = 0,
    this.failure,
  });

  final List<Job> jobs;
  final JobStats stats;
  final DateTime syncedAt;
  final bool isSyncing;

  /// 离线 outbox 待传条数（P04 顶部同步状态条用）。
  final int pendingUploads;
  final Failure? failure;

  TodayJobsLoadSuccess copyWith({
    List<Job>? jobs,
    JobStats? stats,
    DateTime? syncedAt,
    bool? isSyncing,
    int? pendingUploads,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return TodayJobsLoadSuccess(
      jobs: jobs ?? this.jobs,
      stats: stats ?? this.stats,
      syncedAt: syncedAt ?? this.syncedAt,
      isSyncing: isSyncing ?? this.isSyncing,
      pendingUploads: pendingUploads ?? this.pendingUploads,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [
    jobs,
    stats,
    syncedAt,
    isSyncing,
    pendingUploads,
    failure,
  ];
}
