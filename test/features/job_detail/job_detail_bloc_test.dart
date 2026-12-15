import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seito_licence_app/features/job_detail/bloc/job_detail_bloc.dart';
import 'package:seito_licence_app/features/job_detail/bloc/job_detail_event.dart';
import 'package:seito_licence_app/features/job_detail/bloc/job_detail_state.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_category.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
import 'package:seito_licence_app/features/today_jobs/domain/repositories/jobs_repository.dart';
import 'package:test/test.dart';

class _MockJobsRepository extends Mock implements JobsRepository {}

Job _job(String id,
        {JobStatus status = JobStatus.pending, DateTime? expectedArriveAt}) =>
    Job(
      jobId: id,
      jobNo: 'job-$id',
      shopName: 'shop-$id',
      problem: 'p',
      createdAt: DateTime(2026, 12, 14, 9),
      expectedArriveAt: expectedArriveAt,
      assigneeName: 'tester',
      category: JobCategory.normal,
      distanceMeters: null,
      myStatus: status,
    );

void main() {
  final fixedNow = DateTime(2026, 12, 14, 15, 0);
  late _MockJobsRepository repo;

  JobDetailBloc build(Job job) => JobDetailBloc(
        job: job,
        jobsRepository: repo,
        now: () => fixedNow,
      );

  setUp(() => repo = _MockJobsRepository());

  blocTest<JobDetailBloc, JobDetailState>(
    'depart request without conflicts emits confirming with empty list',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer(
        (_) async => [_job('other')],
      );
      return build(_job('self'));
    },
    act: (bloc) => bloc.add(const JobDetailDepartRequested()),
    expect: () => [
      isA<JobDetailChecking>(),
      isA<JobDetailConfirming>()
          .having((s) => s.conflicts, 'conflicts', isEmpty),
    ],
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'depart request lists bookings starting within 1h',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer(
        (_) async => [
          _job('booked',
              expectedArriveAt: fixedNow.add(const Duration(minutes: 30))),
        ],
      );
      return build(_job('self'));
    },
    act: (bloc) => bloc.add(const JobDetailDepartRequested()),
    expect: () => [
      isA<JobDetailChecking>(),
      isA<JobDetailConfirming>()
          .having((s) => s.conflicts.single.jobId, 'conflict', 'booked'),
    ],
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'confirmed depart transitions job to enRoute',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      when(() => repo.depart('self')).thenAnswer((_) async {});
      return build(_job('self'));
    },
    act: (bloc) async {
      bloc.add(const JobDetailDepartRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const JobDetailDepartConfirmed());
    },
    expect: () => [
      isA<JobDetailChecking>(),
      isA<JobDetailConfirming>(),
      isA<JobDetailSubmitting>(),
      isA<JobDetailReady>()
          .having((s) => s.job.myStatus, 'status', JobStatus.enRoute),
    ],
    verify: (_) => verify(() => repo.depart('self')).called(1),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'dismissed dialog returns to ready without calling repo',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      return build(_job('self'));
    },
    act: (bloc) async {
      bloc.add(const JobDetailDepartRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const JobDetailDepartDismissed());
    },
    expect: () => [
      isA<JobDetailChecking>(),
      isA<JobDetailConfirming>(),
      isA<JobDetailReady>()
          .having((s) => s.job.myStatus, 'status', JobStatus.pending),
    ],
    verify: (_) => verifyNever(() => repo.depart(any())),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'cancel depart on enRoute returns job to pending',
    build: () {
      when(() => repo.cancelDepart('self')).thenAnswer((_) async {});
      return build(_job('self', status: JobStatus.enRoute));
    },
    act: (bloc) => bloc.add(const JobDetailDepartCancelRequested()),
    expect: () => [
      isA<JobDetailSubmitting>(),
      isA<JobDetailReady>()
          .having((s) => s.job.myStatus, 'status', JobStatus.pending),
    ],
    verify: (_) => verify(() => repo.cancelDepart('self')).called(1),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'illegal depart on completed job is rejected by state machine',
    build: () => build(_job('self', status: JobStatus.completed)),
    act: (bloc) => bloc.add(const JobDetailDepartRequested()),
    expect: () => <JobDetailState>[],
    verify: (_) {
      verifyNever(repo.fetchTodayJobs);
      verifyNever(() => repo.depart(any()));
    },
  );
}
