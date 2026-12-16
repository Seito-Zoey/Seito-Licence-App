import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seito_licence_app/features/arrival/bloc/arrival_bloc.dart';
import 'package:seito_licence_app/features/arrival/bloc/arrival_event.dart';
import 'package:seito_licence_app/features/arrival/bloc/arrival_state.dart';
import 'package:seito_licence_app/features/arrival/domain/entities/device_position.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_category.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
import 'package:seito_licence_app/features/today_jobs/domain/repositories/jobs_repository.dart';
import 'package:seito_licence_app/shared/error/failure.dart';
import 'package:test/test.dart';

class _MockJobsRepository extends Mock implements JobsRepository {}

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

const _near =
    DevicePosition(lat: _shopLat, lng: _shopLng, accuracyM: 10); // 0m
const _far = DevicePosition(lat: 22.4, lng: 114.3, accuracyM: 10); // ~17km

void main() {
  late _MockJobsRepository repo;

  ArrivalBloc build(Job job) =>
      ArrivalBloc(job: job, jobsRepository: repo);

  setUp(() => repo = _MockJobsRepository());

  blocTest<ArrivalBloc, ArrivalState>(
    'confirm within fence transitions to onSite and calls repo with GPS',
    build: () {
      when(() => repo.arrive('J1', lat: _near.lat, lng: _near.lng))
          .thenAnswer((_) async {});
      return build(_job('J1'));
    },
    act: (bloc) => bloc.add(const ArrivalConfirmRequested(_near)),
    expect: () => [
      isA<ArrivalSubmitting>(),
      isA<ArrivalConfirmed>()
          .having((s) => s.job.myStatus, 'status', JobStatus.onSite),
    ],
    verify: (_) =>
        verify(() => repo.arrive('J1', lat: _near.lat, lng: _near.lng))
            .called(1),
  );

  blocTest<ArrivalBloc, ArrivalState>(
    'confirm beyond 100m emits geofenceReject without calling repo',
    build: () => build(_job('J1')),
    act: (bloc) => bloc.add(const ArrivalConfirmRequested(_far)),
    expect: () => [
      isA<ArrivalFailure>()
          .having((s) => s.failure.code, 'code', FailureCode.geofenceReject),
    ],
    verify: (_) => verifyNever(
        () => repo.arrive(any(), lat: any(named: 'lat'), lng: any(named: 'lng'))),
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
    'illegal confirm on completed job rejected by state machine',
    build: () => build(_job('J1', status: JobStatus.completed)),
    act: (bloc) => bloc.add(const ArrivalConfirmRequested(_near)),
    expect: () => <ArrivalState>[],
    verify: (_) => verifyNever(
        () => repo.arrive(any(), lat: any(named: 'lat'), lng: any(named: 'lng'))),
  );
}
