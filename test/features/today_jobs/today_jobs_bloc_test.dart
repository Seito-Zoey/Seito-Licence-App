import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seito_licence_app/features/today_jobs/bloc/today_jobs_bloc.dart';
import 'package:seito_licence_app/features/today_jobs/bloc/today_jobs_event.dart';
import 'package:seito_licence_app/features/today_jobs/bloc/today_jobs_state.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_category.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
import 'package:seito_licence_app/features/today_jobs/domain/repositories/jobs_repository.dart';
import 'package:test/test.dart';

class _MockJobsRepository extends Mock implements JobsRepository {}

Job _job(String id, JobStatus status) => Job(
      jobId: id,
      jobNo: 'job-$id',
      shopName: 'shop',
      problem: 'problem',
      createdAt: DateTime(2026, 12, 14, 9),
      expectedArriveAt: null,
      assigneeName: 'tester',
      category: JobCategory.normal,
      distanceMeters: 100,
      myStatus: status,
    );

void main() {
  late _MockJobsRepository repo;

  setUp(() {
    repo = _MockJobsRepository();
    // 初始化会自动刷新一次；默认成功，失败路径见 today_jobs_sync_failure_test
    when(() => repo.refresh()).thenAnswer((_) async {});
  });

  blocTest<TodayJobsBloc, TodayJobsState>(
    'loads jobs and computes stats',
    build: () {
      when(repo.watchTodayJobs).thenAnswer(
        (_) => Stream.value([
          _job('a', JobStatus.pending),
          _job('b', JobStatus.completed),
          _job('c', JobStatus.removedByServer),
        ]),
      );
      return TodayJobsBloc(jobsRepository: repo);
    },
    act: (bloc) => bloc.add(const TodayJobsStarted()),
    expect: () => [
      isA<TodayJobsLoadInProgress>(),
      isA<TodayJobsLoadSuccess>()
          .having((s) => s.jobs.length, 'jobs', 3)
          .having((s) => s.stats.pending, 'pending', 1)
          .having((s) => s.stats.completed, 'completed', 1),
    ],
  );

  blocTest<TodayJobsBloc, TodayJobsState>(
    'drops duplicate sync while syncing',
    build: () {
      when(repo.watchTodayJobs).thenAnswer(
        (_) => Stream.value([_job('a', JobStatus.pending)]),
      );
      when(repo.refresh).thenAnswer(
        (_) => Future.delayed(const Duration(milliseconds: 50)),
      );
      return TodayJobsBloc(jobsRepository: repo);
    },
    act: (bloc) async {
      bloc.add(const TodayJobsStarted());
      await Future<void>.delayed(Duration.zero);
      // 初始化会自动刷新一次，先清掉计数，只看重复 sync 是否被丢弃
      clearInteractions(repo);
      bloc
        ..add(const TodayJobsSyncRequested())
        ..add(const TodayJobsSyncRequested());
    },
    wait: const Duration(milliseconds: 200),
    verify: (_) => verify(repo.refresh).called(1),
  );
}
