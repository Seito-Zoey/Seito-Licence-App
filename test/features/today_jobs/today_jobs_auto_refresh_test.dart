import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/today_jobs/bloc/today_jobs_bloc.dart';
import 'package:seito_licence_app/features/today_jobs/bloc/today_jobs_event.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/repositories/jobs_repository.dart';

class _StubJobsRepository implements JobsRepository {
  int refreshCalls = 0;

  @override
  Stream<List<Job>> watchTodayJobs() => Stream<List<Job>>.value(const []);

  @override
  Future<List<Job>> fetchTodayJobs() async => const [];

  @override
  Future<void> refresh() async => refreshCalls++;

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
  test('初始化完成后自动刷新一次工单', () async {
    final repo = _StubJobsRepository();
    final bloc = TodayJobsBloc(jobsRepository: repo);

    bloc.add(const TodayJobsStarted());
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(repo.refreshCalls, 1);

    await bloc.close();
  });
}
