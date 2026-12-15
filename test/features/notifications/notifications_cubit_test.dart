import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/notifications/bloc/notifications_cubit.dart';
import 'package:seito_licence_app/features/notifications/domain/entities/push_message.dart';
import 'package:seito_licence_app/features/notifications/domain/repositories/push_gateway.dart';
import 'package:seito_licence_app/features/today_jobs/bloc/today_jobs_bloc.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/repositories/jobs_repository.dart';
import 'package:seito_licence_app/shared/network/job_event_gateway.dart';

class _FakeEvents implements JobEventSource {
  final eventsController = StreamController<JobEvent>.broadcast();
  final connectionController = StreamController<bool>.broadcast();

  @override
  Stream<JobEvent> get events => eventsController.stream;

  @override
  Stream<bool> get connection => connectionController.stream;

  @override
  void connect() {}

  @override
  void dispose() {
    eventsController.close();
    connectionController.close();
  }
}

class _StubPush implements PushGateway {
  @override
  Future<void> init() async {}

  @override
  Future<String?> getToken() async => null;

  @override
  Stream<PushMessage> get messages => const Stream.empty();
}

class _StubJobs implements JobsRepository {
  @override
  Stream<List<Job>> watchTodayJobs() => Stream<List<Job>>.value(const []);

  @override
  Future<List<Job>> fetchTodayJobs() async => const [];

  @override
  Future<void> refresh() async {}

  @override
  Future<void> depart(String jobId) async {}

  @override
  Future<void> cancelDepart(String jobId) async {}

  @override
  Future<void> arrive(String jobId, {required double lat, required double lng}) async {}

  @override
  Future<void> cancelArrive(String jobId) async {}

  @override
  Future<void> submit(String jobId) async {}
}

void main() {
  test('job.created 事件写入 lastCreatedJobNo', () async {
    final events = _FakeEvents();
    final cubit = NotificationsCubit(
      gateway: _StubPush(),
      todayJobsBloc: TodayJobsBloc(jobsRepository: _StubJobs()),
      jobEvents: events,
    );

    events.eventsController.add(
      const JobEvent(type: 'job.created', jobId: 'J1', jobNo: '2610-1'),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(cubit.state.lastCreatedJobNo, '2610-1');

    await cubit.close();
    events.dispose();
  });

  test('同一 jobNo 重复事件只提示一次', () async {
    final events = _FakeEvents();
    final cubit = NotificationsCubit(
      gateway: _StubPush(),
      todayJobsBloc: TodayJobsBloc(jobsRepository: _StubJobs()),
      jobEvents: events,
    );
    var emissions = 0;
    final sub = cubit.stream.listen((_) => emissions++);

    const event = JobEvent(type: 'job.created', jobId: 'J1', jobNo: '2610-1');
    events.eventsController
      ..add(event)
      ..add(event);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(emissions, 1);

    await sub.cancel();
    await cubit.close();
    events.dispose();
  });

  test('job.updated 不触发新工单提示', () async {
    final events = _FakeEvents();
    final cubit = NotificationsCubit(
      gateway: _StubPush(),
      todayJobsBloc: TodayJobsBloc(jobsRepository: _StubJobs()),
      jobEvents: events,
    );

    events.eventsController.add(
      const JobEvent(type: 'job.updated', jobId: 'J1', jobNo: '2610-1'),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(cubit.state.lastCreatedJobNo, isNull);

    await cubit.close();
    events.dispose();
  });
}
