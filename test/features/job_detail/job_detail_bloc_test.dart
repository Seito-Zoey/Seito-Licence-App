import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seito_licence_app/features/job_detail/bloc/job_detail_bloc.dart';
import 'package:seito_licence_app/features/job_detail/bloc/job_detail_event.dart';
import 'package:seito_licence_app/features/job_detail/bloc/job_detail_state.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_category.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
import 'package:seito_licence_app/features/arrival/domain/entities/device_position.dart';
import 'package:seito_licence_app/features/arrival/domain/repositories/position_source.dart';
import 'package:seito_licence_app/features/today_jobs/domain/repositories/jobs_repository.dart';
import 'package:seito_licence_app/shared/network/job_event_gateway.dart';
import 'package:test/test.dart';

class _MockJobsRepository extends Mock implements JobsRepository {}

class _FakePositionSource implements PositionSource {
  DevicePosition? position;
  Object? error;

  @override
  Stream<DevicePosition> watch({bool coarse = false}) => const Stream.empty();

  @override
  Future<DevicePosition?> lastKnown() async => position;

  @override
  Future<DevicePosition> current() async {
    if (error != null) throw error!;
    if (position == null) throw const PositionSourceException('denied');
    return position!;
  }

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}
}

class _FakeJobEvents implements JobEventSource {
  final controller = StreamController<JobEvent>.broadcast();

  @override
  Stream<JobEvent> get events => controller.stream;

  @override
  Stream<bool> get connection => const Stream.empty();

  @override
  Stream<SessionRevokedEvent> get sessionRevoked => const Stream.empty();

  @override
  void connect() {}

  @override
  void disconnect() {}

  @override
  void dispose() {}
}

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
  late _FakeJobEvents events;
  late _FakePositionSource positions;

  JobDetailBloc build(
    Job job, {
    _FakeJobEvents? events,
    String? Function()? myStaffId,
    _FakePositionSource? positions,
  }) => JobDetailBloc(
    job: job,
    jobsRepository: repo,
    jobEvents: events,
    myStaffId: myStaffId,
    positionSource: positions,
    now: () => fixedNow,
  );

  setUp(() {
    repo = _MockJobsRepository();
    events = _FakeJobEvents();
    positions = _FakePositionSource();
  });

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
      when(
        () => repo.depart('self', lat: null, lng: null),
      ).thenAnswer((_) async {});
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
    verify: (_) =>
        verify(() => repo.depart('self', lat: null, lng: null)).called(1),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'confirmed depart forwards device position to repo (reserved field)',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      when(
        () => repo.depart('self', lat: 22.3, lng: 114.17),
      ).thenAnswer((_) async {});
      positions.position = const DevicePosition(
        lat: 22.3,
        lng: 114.17,
        accuracyM: 8,
      );
      return build(_job('self'), positions: positions);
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
    verify: (_) =>
        verify(() => repo.depart('self', lat: 22.3, lng: 114.17)).called(1),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'depart without position still departs with no coords',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      when(
        () => repo.depart('self', lat: null, lng: null),
      ).thenAnswer((_) async {});
      positions.error = const PositionSourceException('denied');
      return build(_job('self'), positions: positions);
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
    verify: (_) =>
        verify(() => repo.depart('self', lat: null, lng: null)).called(1),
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
    'depart blocked when another job is in progress',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer(
        (_) async => [_job('busy', status: JobStatus.onSite)],
      );
      return build(_job('self'));
    },
    act: (bloc) => bloc.add(const JobDetailDepartRequested()),
    expect: () => [
      isA<JobDetailChecking>(),
      isA<JobDetailBlocked>()
          .having((s) => s.activeJobs.single.jobId, 'active', 'busy'),
    ],
    verify: (_) => verifyNever(() => repo.depart(any())),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'blocked dialog dismissed returns to ready',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer(
        (_) async => [_job('busy', status: JobStatus.enRoute)],
      );
      return build(_job('self'));
    },
    act: (bloc) async {
      bloc.add(const JobDetailDepartRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const JobDetailDepartDismissed());
    },
    expect: () => [
      isA<JobDetailChecking>(),
      isA<JobDetailBlocked>(),
      isA<JobDetailReady>()
          .having((s) => s.job.myStatus, 'status', JobStatus.pending),
    ],
    verify: (_) => verifyNever(() => repo.depart(any())),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'own job enRoute in fetched list does not count as active conflict',
    build: () {
      // 列表回读含自己的最新状态：排除自身，不构成「一人一单」冲突
      when(repo.fetchTodayJobs).thenAnswer(
        (_) async => [_job('self', status: JobStatus.enRoute)],
      );
      return build(_job('self'));
    },
    act: (bloc) => bloc.add(const JobDetailDepartRequested()),
    expect: () => [
      isA<JobDetailChecking>(),
      isA<JobDetailConfirming>(),
    ],
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'cancel arrive on onSite returns job to enRoute',
    build: () {
      when(() => repo.cancelArrive('self')).thenAnswer((_) async {});
      return build(_job('self', status: JobStatus.onSite));
    },
    act: (bloc) => bloc.add(const JobDetailArriveCancelRequested()),
    expect: () => [
      isA<JobDetailSubmitting>(),
      isA<JobDetailReady>()
          .having((s) => s.job.myStatus, 'status', JobStatus.enRoute),
    ],
    verify: (_) => verify(() => repo.cancelArrive('self')).called(1),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'cancel arrive on pending job is rejected by state machine',
    build: () => build(_job('self')),
    act: (bloc) => bloc.add(const JobDetailArriveCancelRequested()),
    expect: () => <JobDetailState>[],
    verify: (_) => verifyNever(() => repo.cancelArrive(any())),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'go-arrival on pending emits confirming flagged forArrival',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      return build(_job('self'));
    },
    act: (bloc) => bloc.add(const JobDetailGoArrivalRequested()),
    expect: () => [
      isA<JobDetailChecking>(),
      isA<JobDetailConfirming>().having(
        (s) => s.forArrival,
        'forArrival',
        true,
      ),
    ],
    verify: (_) => verifyNever(() => repo.depart(any())),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'go-arrival blocked when another job is in progress',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer(
        (_) async => [_job('busy', status: JobStatus.enRoute)],
      );
      return build(_job('self'));
    },
    act: (bloc) => bloc.add(const JobDetailGoArrivalRequested()),
    expect: () => [
      isA<JobDetailChecking>(),
      isA<JobDetailBlocked>(),
    ],
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'dismissed go-arrival dialog returns to ready',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      return build(_job('self'));
    },
    act: (bloc) async {
      bloc.add(const JobDetailGoArrivalRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const JobDetailDepartDismissed());
    },
    expect: () => [
      isA<JobDetailChecking>(),
      isA<JobDetailConfirming>(),
      isA<JobDetailReady>(),
    ],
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

  blocTest<JobDetailBloc, JobDetailState>(
    'job.updated event refetches detail and re-emits ready',
    build: () {
      when(() => repo.fetchJob('self')).thenAnswer(
        (_) async => _job('self', status: JobStatus.enRoute),
      );
      return build(_job('self'), events: events);
    },
    act: (_) async {
      events.controller.add(
        const JobEvent(type: 'job.updated', jobId: 'self', jobNo: 'job-self'),
      );
      await Future<void>.delayed(Duration.zero);
    },
    expect: () => [
      isA<JobDetailReady>()
          .having((s) => s.job.myStatus, 'status', JobStatus.enRoute),
    ],
    verify: (_) => verify(() => repo.fetchJob('self')).called(1),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'job.deleted event emits removed with deleted reason',
    build: () => build(_job('self'), events: events),
    act: (_) async {
      events.controller.add(
        const JobEvent(type: 'job.deleted', jobId: 'self', jobNo: 'job-self'),
      );
      await Future<void>.delayed(Duration.zero);
    },
    expect: () => [
      isA<JobDetailRemoved>().having(
        (s) => s.reason,
        'reason',
        JobDetailRemovedReason.deleted,
      ),
    ],
    verify: (_) => verifyNever(() => repo.fetchJob(any())),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'job.reassigned away from me emits removed with reassigned reason',
    build: () => build(_job('self'), events: events, myStaffId: () => 'me'),
    act: (_) async {
      events.controller.add(
        const JobEvent(
          type: 'job.reassigned',
          jobId: 'self',
          jobNo: 'job-self',
          fromAssigneeId: 'me',
          toAssigneeId: 'other',
        ),
      );
      await Future<void>.delayed(Duration.zero);
    },
    expect: () => [
      isA<JobDetailRemoved>().having(
        (s) => s.reason,
        'reason',
        JobDetailRemovedReason.reassigned,
      ),
    ],
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'job.reassigned with unclear ownership refetches instead of removing',
    build: () {
      when(() => repo.fetchJob('self')).thenAnswer((_) async => _job('self'));
      return build(_job('self'), events: events, myStaffId: () => 'me');
    },
    act: (_) async {
      events.controller.add(
        const JobEvent(type: 'job.reassigned', jobId: 'self', jobNo: 'job-self'),
      );
      await Future<void>.delayed(Duration.zero);
    },
    expect: () => [isA<JobDetailReady>()],
    verify: (_) => verify(() => repo.fetchJob('self')).called(1),
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'updated event returning null emits removed',
    build: () {
      when(() => repo.fetchJob('self')).thenAnswer((_) async => null);
      return build(_job('self'), events: events);
    },
    act: (_) async {
      events.controller.add(
        const JobEvent(type: 'job.updated', jobId: 'self', jobNo: 'job-self'),
      );
      await Future<void>.delayed(Duration.zero);
    },
    expect: () => [isA<JobDetailRemoved>()],
  );

  blocTest<JobDetailBloc, JobDetailState>(
    'events for other jobIds are ignored',
    build: () => build(_job('self'), events: events),
    act: (_) async {
      events.controller.add(
        const JobEvent(type: 'job.updated', jobId: 'other', jobNo: 'job-other'),
      );
      events.controller.add(
        const JobEvent(type: 'job.deleted', jobId: 'other', jobNo: 'job-other'),
      );
      await Future<void>.delayed(Duration.zero);
    },
    expect: () => <JobDetailState>[],
    verify: (_) => verifyNever(() => repo.fetchJob(any())),
  );
}
