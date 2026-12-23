import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seito_licence_app/features/arrival/bloc/arrival_bloc.dart';
import 'package:seito_licence_app/features/arrival/bloc/arrival_event.dart';
import 'package:seito_licence_app/features/arrival/bloc/arrival_state.dart';
import 'package:seito_licence_app/features/arrival/domain/entities/device_position.dart';
import 'package:seito_licence_app/features/arrival/domain/repositories/position_source.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_category.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
import 'package:seito_licence_app/features/today_jobs/domain/repositories/jobs_repository.dart';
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

const _shopLat = 22.2988;
const _shopLng = 114.1722;

Job _job(String id, {JobStatus status = JobStatus.enRoute}) => Job(
      jobId: id,
      jobNo: 'job-$id',
      shopName: 'shop',
      problem: 'p',
      createdAt: DateTime(2026, 12, 14, 9),
      expectedArriveAt: null,
      assigneeName: 'tester',
      category: JobCategory.normal,
      distanceMeters: null,
      myStatus: status,
      shopLat: _shopLat,
      shopLng: _shopLng,
      region: ShopRegion.hk,
    );

/// 门店坐标缺失的工单（服务端 lat/lng 固定 null 的现状）
Job _jobNoCoords(String id, {JobStatus status = JobStatus.enRoute}) =>
    Job(
      jobId: id,
      jobNo: 'job-$id',
      shopName: 'shop',
      problem: 'p',
      createdAt: DateTime(2026, 12, 14, 9),
      expectedArriveAt: null,
      assigneeName: 'tester',
      category: JobCategory.normal,
      distanceMeters: null,
      myStatus: status,
      region: ShopRegion.hk,
    );

const _near =
    DevicePosition(lat: _shopLat, lng: _shopLng, accuracyM: 10); // 0m
const _far = DevicePosition(lat: 22.4, lng: 114.3, accuracyM: 10); // ~17km

void main() {
  late _MockJobsRepository repo;
  late _FakePositionSource positions;

  ArrivalBloc build(Job job, {_FakePositionSource? source}) =>
      ArrivalBloc(job: job, jobsRepository: repo, positionSource: source);

  setUp(() {
    repo = _MockJobsRepository();
    positions = _FakePositionSource();
  });

  blocTest<ArrivalBloc, ArrivalState>(
    'confirm within fence transitions to onSite and calls repo with GPS',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      when(() => repo.arrive('J1', lat: _near.lat, lng: _near.lng))
          .thenAnswer((_) async {});
      return build(_job('J1'));
    },
    act: (bloc) => bloc.add(const ArrivalConfirmRequested(_near)),
    expect: () => [
      isA<ArrivalChecking>(),
      isA<ArrivalSubmitting>(),
      isA<ArrivalConfirmed>()
          .having((s) => s.job.myStatus, 'status', JobStatus.onSite),
    ],
    verify: (_) =>
        verify(() => repo.arrive('J1', lat: _near.lat, lng: _near.lng))
            .called(1),
  );

  blocTest<ArrivalBloc, ArrivalState>(
    // TODO(location): kDebugMode 下围栏外放行（服务端围栏也临时关闭，便于模拟器联调）。
    // release 行为应恢复为「拒绝且不调 repo」，届时把本用例改回 verifyNever + 空状态。
    'confirm beyond 100m：debug 模式放行并调用 repo',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      when(
        () => repo.arrive(
          any(),
          lat: any(named: 'lat'),
          lng: any(named: 'lng'),
        ),
      ).thenAnswer((_) async {});
      return build(_job('J1'));
    },
    act: (bloc) => bloc.add(const ArrivalConfirmRequested(_far)),
    expect: () => [
      isA<ArrivalChecking>(),
      isA<ArrivalSubmitting>(),
      isA<ArrivalConfirmed>(),
    ],
    verify: (_) => verify(
      () => repo.arrive(any(), lat: any(named: 'lat'), lng: any(named: 'lng')),
    ).called(1),
  );

  blocTest<ArrivalBloc, ArrivalState>(
    // 服务端门店坐标固定 null（guide §7.2）：无坐标时跳过围栏判定，
    // 到场位置照常随请求提交
    'confirm without shop coords skips fence check and arrives',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      when(
        () => repo.arrive(
          'J1',
          lat: any(named: 'lat'),
          lng: any(named: 'lng'),
        ),
      ).thenAnswer((_) async {});
      return build(_jobNoCoords('J1'));
    },
    act: (bloc) => bloc.add(const ArrivalConfirmRequested(_far)),
    expect: () => [
      isA<ArrivalChecking>(),
      isA<ArrivalSubmitting>(),
      isA<ArrivalConfirmed>()
          .having((s) => s.job.myStatus, 'status', JobStatus.onSite),
    ],
    verify: (_) => verify(
      () => repo.arrive('J1', lat: _far.lat, lng: _far.lng),
    ).called(1),
  );

  blocTest<ArrivalBloc, ArrivalState>(
    'confirm with null position resolves position via PositionSource',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      when(
        () => repo.arrive('J1', lat: _near.lat, lng: _near.lng),
      ).thenAnswer((_) async {});
      positions.position = _near;
      return build(_jobNoCoords('J1'), source: positions);
    },
    act: (bloc) => bloc.add(const ArrivalConfirmRequested(null)),
    expect: () => [
      isA<ArrivalChecking>(),
      isA<ArrivalSubmitting>(),
      isA<ArrivalConfirmed>(),
    ],
    verify: (_) => verify(
      () => repo.arrive('J1', lat: _near.lat, lng: _near.lng),
    ).called(1),
  );

  blocTest<ArrivalBloc, ArrivalState>(
    'confirm with null position and no fix arrives without coords',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      when(
        () => repo.arrive('J1', lat: null, lng: null),
      ).thenAnswer((_) async {});
      positions.error = const PositionSourceException('serviceDisabled');
      return build(_jobNoCoords('J1'), source: positions);
    },
    act: (bloc) => bloc.add(const ArrivalConfirmRequested(null)),
    expect: () => [
      isA<ArrivalChecking>(),
      isA<ArrivalSubmitting>(),
      isA<ArrivalConfirmed>()
          .having((s) => s.job.myStatus, 'status', JobStatus.onSite),
    ],
    verify: (_) =>
        verify(() => repo.arrive('J1', lat: null, lng: null)).called(1),
  );

  blocTest<ArrivalBloc, ArrivalState>(
    'confirm blocked when another job is in progress',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer(
        (_) async => [_job('J2', status: JobStatus.onSite)],
      );
      return build(_job('J1'));
    },
    act: (bloc) => bloc.add(const ArrivalConfirmRequested(_near)),
    expect: () => [
      isA<ArrivalChecking>(),
      isA<ArrivalBlocked>()
          .having((s) => s.activeJobs.single.jobId, 'active', 'J2'),
    ],
    verify: (_) => verifyNever(
      () => repo.arrive(any(), lat: any(named: 'lat'), lng: any(named: 'lng')),
    ),
  );

  blocTest<ArrivalBloc, ArrivalState>(
    'blocked dialog dismissed restores ready',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer(
        (_) async => [_job('J2', status: JobStatus.enRoute)],
      );
      return build(_job('J1'));
    },
    act: (bloc) async {
      bloc.add(const ArrivalConfirmRequested(_near));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const ArrivalBlockedDismissed());
    },
    expect: () => [
      isA<ArrivalChecking>(),
      isA<ArrivalBlocked>(),
      isA<ArrivalReady>()
          .having((s) => s.job.myStatus, 'status', JobStatus.enRoute),
    ],
  );

  blocTest<ArrivalBloc, ArrivalState>(
    'cancel arrive returns enRoute → pending via repo',
    build: () {
      when(() => repo.cancelArrive('J1')).thenAnswer((_) async {});
      return build(_job('J1', status: JobStatus.onSite));
    },
    act: (bloc) => bloc.add(const ArrivalCancelRequested()),
    expect: () => [
      isA<ArrivalSubmitting>(),
      isA<ArrivalReady>()
          .having((s) => s.job.myStatus, 'status', JobStatus.enRoute),
    ],
    verify: (_) => verify(() => repo.cancelArrive('J1')).called(1),
  );

  blocTest<ArrivalBloc, ArrivalState>(
    'pending job confirm composes depart then arrive (non-mandatory depart)',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      when(
        () => repo.depart('J1', lat: _near.lat, lng: _near.lng),
      ).thenAnswer((_) async {});
      when(() => repo.arrive('J1', lat: _near.lat, lng: _near.lng))
          .thenAnswer((_) async {});
      return build(_job('J1', status: JobStatus.pending));
    },
    act: (bloc) => bloc.add(const ArrivalConfirmRequested(_near)),
    expect: () => [
      isA<ArrivalChecking>(),
      isA<ArrivalSubmitting>(),
      isA<ArrivalConfirmed>()
          .having((s) => s.job.myStatus, 'status', JobStatus.onSite),
    ],
    verify: (_) {
      // 服务端无 PENDING→ON_SITE 边：必须先 depart 再 arrive
      verifyInOrder([
        () => repo.depart('J1', lat: _near.lat, lng: _near.lng),
        () => repo.arrive('J1', lat: _near.lat, lng: _near.lng),
      ]);
    },
  );

  blocTest<ArrivalBloc, ArrivalState>(
    'pending job: depart ok but arrive fails lands job on enRoute',
    build: () {
      when(repo.fetchTodayJobs).thenAnswer((_) async => <Job>[]);
      when(
        () => repo.depart('J1', lat: _near.lat, lng: _near.lng),
      ).thenAnswer((_) async {});
      when(
        () => repo.arrive(
          'J1',
          lat: any(named: 'lat'),
          lng: any(named: 'lng'),
        ),
      ).thenThrow(Exception('server'));
      return build(_job('J1', status: JobStatus.pending));
    },
    act: (bloc) => bloc.add(const ArrivalConfirmRequested(_near)),
    expect: () => [
      isA<ArrivalChecking>(),
      isA<ArrivalSubmitting>(),
      isA<ArrivalFailure>()
          .having((s) => s.job.myStatus, 'status', JobStatus.enRoute),
    ],
  );

  blocTest<ArrivalBloc, ArrivalState>(
    'illegal confirm on completed job rejected by state machine',
    build: () => build(_job('J1', status: JobStatus.completed)),
    act: (bloc) => bloc.add(const ArrivalConfirmRequested(_near)),
    expect: () => <ArrivalState>[],
    verify: (_) => verifyNever(
        () => repo.arrive(any(), lat: any(named: 'lat'), lng: any(named: 'lng'))),
  );
}
