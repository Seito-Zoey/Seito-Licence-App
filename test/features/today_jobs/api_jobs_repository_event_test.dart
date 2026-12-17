import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/today_jobs/data/repositories/api_jobs_repository.dart';
import 'package:seito_licence_app/shared/network/api_client.dart';
import 'package:seito_licence_app/shared/network/job_event_gateway.dart';

class _FakeEventSource implements JobEventSource {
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

/// 记录 refresh 次数的 ApiClient 替身：仓库 refresh 会调用 /jobs/today
class _CountingApiClient extends ApiClient {
  _CountingApiClient() : super(tokenProvider: () async => null);

  int calls = 0;

  @override
  Future<Object?> get(String path, {Map<String, dynamic>? query}) async {
    calls++;
    return {'jobs': <Object?>[]};
  }
}

void main() {
  test('收到推送事件后自动刷新工单列表', () async {
    final api = _CountingApiClient();
    final source = _FakeEventSource();
    ApiJobsRepository(api, eventSource: source);

    source.eventsController.add(
      const JobEvent(type: 'job.created', jobId: 'J1', jobNo: '2610-1'),
    );
    await Future<void>.delayed(const Duration(milliseconds: 400));

    expect(api.calls, 1);

    source.dispose();
  });

  test('300ms 内多条事件合并为一次刷新', () async {
    final api = _CountingApiClient();
    final source = _FakeEventSource();
    ApiJobsRepository(api, eventSource: source);

    source.eventsController
      ..add(const JobEvent(type: 'job.created', jobId: 'J1', jobNo: '1'))
      ..add(const JobEvent(type: 'job.created', jobId: 'J2', jobNo: '2'))
      ..add(const JobEvent(type: 'job.updated', jobId: 'J3', jobNo: '3'));
    await Future<void>.delayed(const Duration(milliseconds: 400));

    expect(api.calls, 1);

    source.dispose();
  });

  test('job.reassigned：转派给我 → 重拉；原负责人是我 → 重拉', () async {
    final api = _CountingApiClient();
    final source = _FakeEventSource();
    final repo = ApiJobsRepository(api, eventSource: source);
    repo.staffId = '1001';

    source.eventsController.add(
      const JobEvent(
        type: 'job.reassigned',
        jobId: 'J1',
        jobNo: '1',
        fromAssigneeId: '1002',
        toAssigneeId: '1001',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(api.calls, 1);

    source.eventsController.add(
      const JobEvent(
        type: 'job.reassigned',
        jobId: 'J2',
        jobNo: '2',
        fromAssigneeId: '1001',
        toAssigneeId: '1002',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(api.calls, 2);

    source.dispose();
  });

  test('job.reassigned：双方都不是我 → 忽略不刷新（事件为全量广播）', () async {
    final api = _CountingApiClient();
    final source = _FakeEventSource();
    final repo = ApiJobsRepository(api, eventSource: source);
    repo.staffId = '1001';

    source.eventsController.add(
      const JobEvent(
        type: 'job.reassigned',
        jobId: 'J1',
        jobNo: '1',
        fromAssigneeId: '1002',
        toAssigneeId: '1003',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(api.calls, 0);

    source.dispose();
  });

  test('重连成功后补拉一次（首次连接不重复拉）', () async {
    final api = _CountingApiClient();
    final source = _FakeEventSource();
    ApiJobsRepository(api, eventSource: source);

    source.connectionController.add(true);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(api.calls, 0);

    source.connectionController.add(false);
    source.connectionController.add(true);
    await Future<void>.delayed(const Duration(milliseconds: 400));

    expect(api.calls, 1);

    source.dispose();
  });
}
