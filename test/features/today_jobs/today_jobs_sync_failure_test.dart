import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/today_jobs/bloc/today_jobs_bloc.dart';
import 'package:seito_licence_app/features/today_jobs/bloc/today_jobs_event.dart';
import 'package:seito_licence_app/features/today_jobs/bloc/today_jobs_state.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_category.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
import 'package:seito_licence_app/features/today_jobs/domain/repositories/jobs_repository.dart';
import 'package:seito_licence_app/shared/error/failure.dart';
import 'package:seito_licence_app/shared/network/api_exception.dart';

Job _job() => Job(
  jobId: 'J1',
  jobNo: '2612-01001',
  shopName: '店舖',
  problem: '問題',
  createdAt: DateTime(2026, 12, 16, 9),
  expectedArriveAt: null,
  assigneeName: '陳大文',
  category: JobCategory.normal,
  distanceMeters: null,
  myStatus: JobStatus.pending,
);

class _FailingRepo implements JobsRepository {
  _FailingRepo({this.jobs = const []});

  final List<Job> jobs;

  @override
  Stream<List<Job>> watchTodayJobs() => Stream<List<Job>>.value(jobs);

  @override
  Future<List<Job>> fetchTodayJobs() async => jobs;

  @override
  Future<void> refresh() async =>
      throw const ApiException(Failure(FailureCode.offline));

  @override
  Future<Job?> fetchJob(String jobId) async => null;

  @override
  Future<void> depart(String jobId, {double? lat, double? lng}) async {}

  @override
  Future<void> cancelDepart(String jobId) async {}

  @override
  Future<void> arrive(String jobId, {double? lat, double? lng}) async {}

  @override
  Future<void> cancelArrive(String jobId) async {}

  @override
  Future<void> submit(String jobId) async {}
}

void main() {
  test('手动同步失败：不抛到顶层，状态带 failure 供 UI 提示', () async {
    final bloc = TodayJobsBloc(jobsRepository: _FailingRepo(jobs: [_job()]));

    bloc.add(const TodayJobsStarted());
    await Future<void>.delayed(const Duration(milliseconds: 30));
    bloc.add(const TodayJobsSyncRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final state = bloc.state;
    expect(state, isA<TodayJobsLoadSuccess>());
    expect((state as TodayJobsLoadSuccess).isSyncing, isFalse);
    expect(state.failure?.code, FailureCode.offline);

    await bloc.close();
  });

  test('启动时后端不可达且无缓存：整页错误态', () async {
    final bloc = TodayJobsBloc(jobsRepository: _FailingRepo());

    bloc.add(const TodayJobsStarted());
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(bloc.state, isA<TodayJobsLoadFailure>());
    expect((bloc.state as TodayJobsLoadFailure).failure.code, FailureCode.offline);

    await bloc.close();
  });
}
