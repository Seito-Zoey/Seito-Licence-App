import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/today_jobs/data/repositories/api_jobs_repository.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
import 'package:seito_licence_app/shared/network/api_client.dart';
import 'package:seito_licence_app/shared/network/api_exception.dart';
import 'package:seito_licence_app/shared/error/failure.dart';

class _FakeApi extends ApiClient {
  _FakeApi({this.failure, this.getFailure, this.jobs = const [], this.job})
    : super(tokenProvider: () async => null);

  final ApiException? failure;

  /// 仅 GET 抛错（详情 404 等场景；patch 仍走 [failure]）
  final ApiException? getFailure;
  final List<Map<String, Object?>> jobs;

  /// GET /jobs/{id} 单条详情响应（data 即工单本体）
  final Map<String, Object?>? job;
  final patches = <Map<String, Object?>>[];
  int getCalls = 0;

  @override
  Future<Object?> patch(String path, {Object? body}) async {
    patches.add({'path': path, 'body': body});
    if (failure != null) throw failure!;
    return <String, Object?>{};
  }

  @override
  Future<Object?> get(String path, {Map<String, dynamic>? query}) async {
    getCalls++;
    if (path.startsWith('/jobs/')) {
      if (getFailure != null) throw getFailure!;
      return job;
    }
    return {'jobs': jobs};
  }
}

Map<String, Object?> _jobJson(String jobId, {String myStatus = 'pending'}) => {
  'jobId': jobId,
  'jobNo': '2612-0$jobId',
  'myStatus': myStatus,
  'status': 'OPEN',
  'category': 'normal',
  'problem': 'x',
  'createdAt': '2026-12-16T01:00:00.000Z',
  'shop': {'shopCode': 'SH1', 'name': '店', 'lat': 22.3, 'lng': 114.1},
};

Map<String, Object?> _firstPatch(_FakeApi api) => api.patches.single;

void main() {
  test(
    'depart：PATCH /jobs/{id}/staff-status {status:EN_ROUTE}，成功后刷新',
    () async {
      final api = _FakeApi();
      final repo = ApiJobsRepository(api);

      await repo.depart('J2026-1001');
      await Future<void>.delayed(const Duration(milliseconds: 400));

      final patch = _firstPatch(api);
      expect(patch['path'], '/jobs/J2026-1001/staff-status');
      expect(patch['body'], {'status': 'EN_ROUTE'});
      expect(api.getCalls, 1, reason: '成功后应触发一次刷新');
    },
  );

  test('arrive：{status:ON_SITE, lat, lng}', () async {
    final api = _FakeApi();
    final repo = ApiJobsRepository(api);

    await repo.arrive('J2026-1001', lat: 22.2989, lng: 114.1723);

    expect(_firstPatch(api)['body'], {
      'status': 'ON_SITE',
      'lat': 22.2989,
      'lng': 114.1723,
    });
  });

  test('submit：PATCH staff-status {status:COMPLETED}，完工单刷新后不丢', () async {
    final api = _FakeApi(jobs: [_jobJson('J1')]);
    final repo = ApiJobsRepository(api);
    await repo.fetchTodayJobs();

    await repo.submit('J1');

    final patch = _firstPatch(api);
    expect(patch['path'], '/jobs/J1/staff-status');
    expect(patch['body'], {'status': 'COMPLETED'});

    // 后端完工后列表不再回该单（服务端只回 OPEN）；
    // fake 同步掉 J1 模拟真实行为，再触发防抖刷新验证 completed 不丢
    api.jobs.clear();
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final jobs = await repo.fetchTodayJobs();
    expect(jobs.single.myStatus, JobStatus.completed);
  });

  test('submit 服务端未实现 COMPLETED（403102）：降级本地完工，刷新不丢', () async {
    final api = _FakeApi(
      jobs: [_jobJson('J1')],
      failure: ApiException(
        const Failure(FailureCode.illegalTransition, rawCode: 403102),
      ),
    );
    final repo = ApiJobsRepository(api);
    await repo.fetchTodayJobs();

    // 未实现的拒绝降级为本地完工，不上抛
    await repo.submit('J1');

    // 服务端仍回 OPEN 的 J1：本地 completed 钉住，不被刷新顶掉
    final jobs = await repo.fetchTodayJobs();
    expect(jobs.single.myStatus, JobStatus.completed);
  });

  test('API 完工成功后服务端仍回 OPEN（合法重开）：以服务端为准不 pin', () async {
    final api = _FakeApi(jobs: [_jobJson('J1')]);
    final repo = ApiJobsRepository(api);
    await repo.fetchTodayJobs();

    // patch 200：服务端已记录这次完工，不属于降级完工
    await repo.submit('J1');

    // 服务端仍把 J1 放在 OPEN（重开场景）：不 pin，
    // 以服务端 myStatus 为准——只有降级完工的单才钉住
    final jobs = await repo.fetchTodayJobs();
    expect(jobs.single.myStatus, JobStatus.pending);
  });

  test('submit 真实错误（401 会话失效）：上抛且不标完工', () async {
    final api = _FakeApi(
      jobs: [_jobJson('J1')],
      failure: ApiException(
        const Failure(FailureCode.unauthorized, rawCode: 401100),
      ),
    );
    final repo = ApiJobsRepository(api);
    await repo.fetchTodayJobs();

    await expectLater(
      repo.submit('J1'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.failure.code,
          'code',
          FailureCode.unauthorized,
        ),
      ),
    );
    final jobs = await repo.fetchTodayJobs();
    expect(jobs.single.myStatus, JobStatus.pending);
  });

  test('围栏拒绝：403101 ApiException 上抛且不触发刷新', () async {
    final api = _FakeApi(
      failure: ApiException(
        const Failure(FailureCode.geofenceReject, rawCode: 403101),
      ),
    );
    final repo = ApiJobsRepository(api);

    await expectLater(
      repo.arrive('J2026-1001', lat: 22.4, lng: 114.3),
      throwsA(
        isA<ApiException>()
            .having((e) => e.failure.code, 'code', FailureCode.geofenceReject)
            .having((e) => e.failure.rawCode, 'rawCode', 403101),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(api.getCalls, 0, reason: '失败不应触发刷新');
  });

  test('op 成功后本地状态乐观更新并广播（不等回读）', () async {
    final api = _FakeApi(jobs: [_jobJson('J1'), _jobJson('J2')]);
    final repo = ApiJobsRepository(api);
    await repo.fetchTodayJobs();

    final snapshots = <List<JobStatus>>[];
    final sub = repo.watchTodayJobs().listen(
      (jobs) => snapshots.add(jobs.map((j) => j.myStatus).toList()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));

    await repo.depart('J1');
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(snapshots.last, [
      JobStatus.enRoute,
      JobStatus.pending,
    ], reason: 'depart 后 J1 应立即广播 enRoute，不等 _scheduleRefresh 的回读');

    await sub.cancel();
  });

  test('缓存中不存在的 jobId 不广播', () async {
    final api = _FakeApi(jobs: [_jobJson('J1')]);
    final repo = ApiJobsRepository(api);
    await repo.fetchTodayJobs();

    var broadcasts = 0;
    final sub = repo.watchTodayJobs().listen((_) => broadcasts++);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    broadcasts = 0;

    await repo.depart('J-NOPE');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(broadcasts, 0);

    await sub.cancel();
  });

  test('解析容错：缺 jobId 的记录跳过，字段类型漂移不炸整页', () async {
    final api = _FakeApi(
      jobs: [
        _jobJson('J1'),
        {'jobId': 123}, // 类型错 → 跳过
        {'jobNo': '2612-0002'}, // 缺 jobId → 跳过
        {
          ..._jobJson('J4'),
          'maintenanceAt': 1700000000, // 非字符串 → serviceTime null
          'assignee': {'nameEn': 'Frankie Chan'},
          'client': {'clientCode': 'C9', 'name': '稻香'},
          'shop': {'lat': '22.3', 'lng': 'bad'},
        },
      ],
    );
    final repo = ApiJobsRepository(api);

    final jobs = await repo.fetchTodayJobs();

    expect(jobs.map((j) => j.jobId), ['J1', 'J4']);
    final j4 = jobs.last;
    expect(j4.serviceTime, isNull);
    expect(j4.assigneeName, 'Frankie Chan');
    expect(j4.clientCode, 'C9');
    expect(j4.shopLat, isNull);
    expect(j4.shopLng, isNull);
  });

  test('fetchJob：GET /jobs/{id} data 即工单本体；已缓存条目原地更新', () async {
    final api = _FakeApi(
      jobs: [_jobJson('J1'), _jobJson('J2')],
      job: _jobJson('J1', myStatus: 'enRoute'),
    );
    final repo = ApiJobsRepository(api);
    await repo.fetchTodayJobs();

    final snapshots = <List<JobStatus>>[];
    final sub = repo.watchTodayJobs().listen(
      (jobs) => snapshots.add(jobs.map((j) => j.myStatus).toList()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));

    final job = await repo.fetchJob('J1');

    expect(job?.jobId, 'J1');
    expect(job?.myStatus, JobStatus.enRoute);
    expect(snapshots.last, [
      JobStatus.enRoute,
      JobStatus.pending,
    ], reason: '缓存里已有 J1 时应原地更新并广播');

    await sub.cancel();
  });

  test('fetchJob：404 归一为 null 并把该单移出列表缓存', () async {
    final api = _FakeApi(
      jobs: [_jobJson('J1'), _jobJson('J2')],
      getFailure: ApiException(
        const Failure(FailureCode.jobNotFound, rawCode: 404100),
      ),
    );
    final repo = ApiJobsRepository(api);
    await repo.fetchTodayJobs();

    final snapshots = <List<String>>[];
    final sub = repo.watchTodayJobs().listen(
      (jobs) => snapshots.add(jobs.map((j) => j.jobId).toList()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));

    final job = await repo.fetchJob('J1');

    expect(job, isNull);
    expect(snapshots.last, ['J2'], reason: '404 应把 J1 移出缓存并广播');

    await sub.cancel();
  });
}
