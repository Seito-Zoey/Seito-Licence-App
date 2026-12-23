import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/notifications/bloc/notifications_cubit.dart';
import 'package:seito_licence_app/features/notifications/domain/entities/push_message.dart';
import 'package:seito_licence_app/features/notifications/domain/repositories/push_gateway.dart';
import 'package:seito_licence_app/features/today_jobs/bloc/today_jobs_bloc.dart';
import 'package:seito_licence_app/features/today_jobs/bloc/today_jobs_event.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_category.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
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
  Stream<SessionRevokedEvent> get sessionRevoked => const Stream.empty();

  @override
  void connect() {}

  @override
  void disconnect() {}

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
  _StubJobs([this.jobs = const []]);

  final List<Job> jobs;

  @override
  Stream<List<Job>> watchTodayJobs() => Stream<List<Job>>.value(jobs);

  @override
  Future<List<Job>> fetchTodayJobs() async => jobs;

  @override
  Future<void> refresh() async {}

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

Job _job(String id) => Job(
      jobId: id,
      jobNo: '2610-$id',
      shopName: 'shop',
      problem: 'problem',
      createdAt: DateTime(2026, 12, 14, 9),
      expectedArriveAt: null,
      assigneeName: 'tester',
      category: JobCategory.normal,
      distanceMeters: 100,
      myStatus: JobStatus.pending,
    );

Future<NotificationsCubit> _buildCubit(
  _FakeEvents events, {
  List<Job> jobs = const [],
  String? Function()? myStaffId,
  bool Function(String jobId)? isRecentLocalOp,
}) async {
  final bloc = TodayJobsBloc(jobsRepository: _StubJobs(jobs))
    ..add(const TodayJobsStarted());
  final cubit = NotificationsCubit(
    gateway: _StubPush(),
    todayJobsBloc: bloc,
    jobEvents: events,
    myStaffId: myStaffId,
    isRecentLocalOp: isRecentLocalOp,
  );
  // 等列表落库，让 cubit 拿到 _myJobIds
  await Future<void>.delayed(const Duration(milliseconds: 20));
  return cubit;
}

Future<void> _pump() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  test('job.created 事件写入 lastJobEvent', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(events);

    events.eventsController.add(
      const JobEvent(type: 'job.created', jobId: 'J1', jobNo: '2610-1'),
    );
    await _pump();

    expect(cubit.state.lastJobEvent?.type, 'job.created');
    expect(cubit.state.lastJobEvent?.jobNo, '2610-1');

    await cubit.close();
    events.dispose();
  });

  test('同一事件重复推送只提示一次', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(events);
    var emissions = 0;
    final sub = cubit.stream.listen((_) => emissions++);

    const event = JobEvent(type: 'job.created', jobId: 'J1', jobNo: '2610-1');
    events.eventsController
      ..add(event)
      ..add(event);
    await _pump();

    expect(emissions, 1);

    await sub.cancel();
    await cubit.close();
    events.dispose();
  });

  test('派给其他员工的 job.created 不提示（按 assigneeId 过滤）', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(events, myStaffId: () => '0000001');

    events.eventsController.add(
      const JobEvent(
        type: 'job.created',
        jobId: 'J1',
        jobNo: '2610-1',
        assigneeId: '0000002',
      ),
    );
    await _pump();

    expect(cubit.state.lastJobEvent, isNull);

    await cubit.close();
    events.dispose();
  });

  test('job.updated 在我列表中 → 内容变更提示', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(
      events,
      jobs: [_job('J1')],
      myStaffId: () => '0000001',
    );

    events.eventsController.add(
      const JobEvent(
        type: 'job.updated',
        jobId: 'J1',
        jobNo: '2610-1',
        assigneeId: '0000001',
      ),
    );
    await _pump();

    expect(cubit.state.lastJobEvent?.type, 'job.updated');

    await cubit.close();
    events.dispose();
  });

  test('job.updated 且 assigneeId 变成别人 → 转派提示', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(
      events,
      jobs: [_job('J1')],
      myStaffId: () => '0000001',
    );

    events.eventsController.add(
      const JobEvent(
        type: 'job.updated',
        jobId: 'J1',
        jobNo: '2610-1',
        assigneeId: '0000002',
      ),
    );
    await _pump();

    expect(cubit.state.lastJobEvent?.type, 'job.reassigned');

    await cubit.close();
    events.dispose();
  });

  test('job.updated 指向非本人员工且不在列表 → 不提示', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(events, myStaffId: () => '0000001');

    events.eventsController.add(
      const JobEvent(
        type: 'job.updated',
        jobId: 'J9',
        jobNo: '2610-9',
        assigneeId: '0000002',
      ),
    );
    await _pump();

    expect(cubit.state.lastJobEvent, isNull);

    await cubit.close();
    events.dispose();
  });

  test('job.reassigned 转派给我（不在列表）→ 新单提示', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(events, myStaffId: () => '0000001');

    events.eventsController.add(
      const JobEvent(
        type: 'job.reassigned',
        jobId: 'J1',
        jobNo: '2610-1',
        assigneeId: '0000001',
      ),
    );
    await _pump();

    expect(cubit.state.lastJobEvent?.type, 'job.created');

    await cubit.close();
    events.dispose();
  });

  test('job.reassigned 我的单转给别人 → 转派提示', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(
      events,
      jobs: [_job('J1')],
      myStaffId: () => '0000001',
    );

    events.eventsController.add(
      const JobEvent(
        type: 'job.reassigned',
        jobId: 'J1',
        jobNo: '2610-1',
        assigneeId: '0000002',
      ),
    );
    await _pump();

    expect(cubit.state.lastJobEvent?.type, 'job.reassigned');

    await cubit.close();
    events.dispose();
  });

  test('job.reassigned 与我无关（他人工单互转）→ 不提示', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(events, myStaffId: () => '0000001');

    events.eventsController.add(
      const JobEvent(
        type: 'job.reassigned',
        jobId: 'J9',
        jobNo: '2610-9',
        assigneeId: '0000002',
      ),
    );
    await _pump();

    expect(cubit.state.lastJobEvent, isNull);

    await cubit.close();
    events.dispose();
  });

  test('job.reassigned 带 from/toAssigneeId（§9 契约载荷）→ 按字段判归属', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(
      events,
      jobs: [_job('J1')],
      myStaffId: () => '0000001',
    );

    // from=我：即使本地列表尚未加载（myJobIds 为空）也应提示转派
    events.eventsController.add(
      const JobEvent(
        type: 'job.reassigned',
        jobId: 'J2',
        jobNo: '2610-2',
        assigneeId: '0000002',
        fromAssigneeId: '0000001',
        toAssigneeId: '0000002',
      ),
    );
    await _pump();
    expect(cubit.state.lastJobEvent?.type, 'job.reassigned');
    expect(cubit.state.lastJobEvent?.jobId, 'J2');

    // to=我：新单提示
    events.eventsController.add(
      const JobEvent(
        type: 'job.reassigned',
        jobId: 'J3',
        jobNo: '2610-3',
        assigneeId: '0000001',
        fromAssigneeId: '0000002',
        toAssigneeId: '0000001',
      ),
    );
    await _pump();
    expect(cubit.state.lastJobEvent?.type, 'job.created');
    expect(cubit.state.lastJobEvent?.jobId, 'J3');

    await cubit.close();
    events.dispose();
  });

  test('同一工单两次不同 id 的 job.updated → 两次都提示', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(
      events,
      jobs: [_job('J1')],
      myStaffId: () => '0000001',
    );
    var emissions = 0;
    final sub = cubit.stream.listen((_) => emissions++);

    events.eventsController
      ..add(
        const JobEvent(
          type: 'job.updated',
          jobId: 'J1',
          jobNo: '2610-1',
          assigneeId: '0000001',
          id: 'evt-1',
        ),
      )
      ..add(
        const JobEvent(
          type: 'job.updated',
          jobId: 'J1',
          jobNo: '2610-1',
          assigneeId: '0000001',
          id: 'evt-2',
        ),
      );
    await _pump();

    expect(emissions, 2);

    await sub.cancel();
    await cubit.close();
    events.dispose();
  });

  test('同一 id 事件重放只提示一次', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(events);
    var emissions = 0;
    final sub = cubit.stream.listen((_) => emissions++);

    const event = JobEvent(
      type: 'job.created',
      jobId: 'J1',
      jobNo: '2610-1',
      id: 'evt-1',
    );
    events.eventsController
      ..add(event)
      ..add(event);
    await _pump();

    expect(emissions, 1);

    await sub.cancel();
    await cubit.close();
    events.dispose();
  });

  test('本机刚写过的工单回推 job.updated → 不提示', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(
      events,
      jobs: [_job('J1')],
      myStaffId: () => '0000001',
      isRecentLocalOp: (jobId) => jobId == 'J1',
    );

    events.eventsController.add(
      const JobEvent(
        type: 'job.updated',
        jobId: 'J1',
        jobNo: '2610-1',
        assigneeId: '0000001',
      ),
    );
    await _pump();

    expect(cubit.state.lastJobEvent, isNull);

    await cubit.close();
    events.dispose();
  });

  test('本机刚完工的工单回推 job.completed → 不提示', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(
      events,
      jobs: [_job('J1')],
      myStaffId: () => '0000001',
      isRecentLocalOp: (jobId) => jobId == 'J1',
    );

    events.eventsController.add(
      const JobEvent(
        type: 'job.completed',
        jobId: 'J1',
        jobNo: '2610-1',
        assigneeId: '0000001',
      ),
    );
    await _pump();

    expect(cubit.state.lastJobEvent, isNull);

    await cubit.close();
    events.dispose();
  });

  test('job.cancelled 命中我的工单 → 删除提示', () async {
    final events = _FakeEvents();
    final cubit = await _buildCubit(
      events,
      jobs: [_job('J1')],
      myStaffId: () => '0000001',
    );

    events.eventsController.add(
      const JobEvent(
        type: 'job.cancelled',
        jobId: 'J1',
        jobNo: '2610-1',
        assigneeId: '0000001',
      ),
    );
    await _pump();

    expect(cubit.state.lastJobEvent?.type, 'job.cancelled');

    await cubit.close();
    events.dispose();
  });
}
