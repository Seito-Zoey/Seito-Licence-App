import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../../../shared/error/failure.dart';
import '../../../../shared/logging/app_logger.dart';
import '../../../../shared/network/api_client.dart';
import '../../../../shared/network/api_exception.dart';
import '../../domain/entities/job.dart';
import '../../domain/entities/job_category.dart';
import '../../domain/entities/job_status.dart';
import '../../domain/repositories/jobs_repository.dart';

/// 真实后端实现（docs/api-reference.md）：
/// - 列表：`GET /jobs/today`（status=OPEN ∧ FIELD_SUPPORT；staffId 暂不带，登录接入后传）
/// - 状态迁移：`POST /sync/batch`（opId 幂等；服务端校验状态机与围栏）
/// - 完工：`PATCH /jobs/{id}/status` → COMPLETED（`job.submit` 同步 op 未实现）
///
/// 本地只缓存最近一次拉取结果；写操作成功后立即 `_pull()` 重拉，
/// 让 `watchTodayJobs` 推的永远是服务端真值（推送/WebSocket 接入前
/// 用它兜底刷新）。
class HttpJobsRepository implements JobsRepository {
  HttpJobsRepository({
    required ApiClient apiClient,
    AppLogger? logger,
    Uuid uuid = const Uuid(),
  }) : _api = apiClient,
       _logger = logger ?? const DevAppLogger(),
       _uuid = uuid;

  final ApiClient _api;
  final AppLogger _logger;
  final Uuid _uuid;

  List<Job>? _cache;
  final _changes = StreamController<List<Job>>.broadcast();

  @override
  Stream<List<Job>> watchTodayJobs() async* {
    final cached = _cache;
    if (cached != null) {
      yield cached;
    } else {
      yield await _pull();
    }
    yield* _changes.stream;
  }

  @override
  Future<List<Job>> fetchTodayJobs() => _pull();

  @override
  Future<void> refresh() async {
    _changes.add(await _pull());
  }

  @override
  Future<void> depart(String jobId) => _syncOp('job.depart', jobId);

  @override
  Future<void> cancelDepart(String jobId) =>
      _syncOp('job.cancel_depart', jobId);

  @override
  Future<void> arrive(
    String jobId, {
    required double lat,
    required double lng,
  }) => _syncOp('job.arrive', jobId, payload: {'lat': lat, 'lng': lng});

  @override
  Future<void> cancelArrive(String jobId) =>
      _syncOp('job.cancel_arrive', jobId);

  @override
  Future<void> submit(String jobId) async {
    await _api.patch('/jobs/$jobId/status', body: {'status': 'COMPLETED'});
    _changes.add(await _pull());
  }

  Future<List<Job>> _pull() async {
    final data = await _api.get('/jobs/today');
    final jobs = [
      for (final raw in (data as Map<String, dynamic>)['jobs'] as List)
        _jobFromJson(raw as Map<String, dynamic>),
    ];
    _cache = jobs;
    _logger.info('jobs.today_pulled', {'count': jobs.length});
    return jobs;
  }

  Future<void> _syncOp(
    String type,
    String jobId, {
    Map<String, Object?> payload = const {},
  }) async {
    final data = await _api.post(
      '/sync/batch',
      body: {
        'operations': [
          {
            'opId': _uuid.v4(),
            'type': type,
            'clientTs': DateTime.now().toUtc().toIso8601String(),
            'payload': {'jobId': jobId, ...payload},
          },
        ],
      },
    );
    // 逐条结果：HTTP 恒 200，成败看 results[].code。
    final results = (data as Map<String, dynamic>)['results'] as List;
    for (final r in results) {
      final code = (r as Map<String, dynamic>)['code'] as int;
      if (code < 200000 || code >= 300000) {
        _logger.warn('jobs.sync_op_rejected', {
          'type': type,
          'jobId': jobId,
          'code': code,
        });
        throw ApiException(
          Failure(ApiException.failureCodeFrom(code), rawCode: code),
        );
      }
    }
    _changes.add(await _pull());
  }

  static Job _jobFromJson(Map<String, dynamic> j) {
    final shop = j['shop'] as Map<String, dynamic>? ?? const {};
    final client = j['client'] as Map<String, dynamic>? ?? const {};
    final assignee = j['assignee'] as Map<String, dynamic>? ?? const {};
    return Job(
      jobId: j['jobId'] as String,
      jobNo: j['jobNo'] as String,
      shopName: shop['name'] as String? ?? '',
      problem: j['problem'] as String? ?? '',
      createdAt: _parseTime(j['createdAt']) ?? DateTime.now(),
      expectedArriveAt: _parseTime(j['expectedArriveAt']),
      assigneeName:
          assignee['name'] as String? ?? assignee['nameEn'] as String? ?? '',
      category: _categoryFrom(j['category'] as String?),
      distanceMeters: null,
      myStatus: _statusFrom(j['myStatus'] as String?),
      clientCode:
          shop['clientCode'] as String? ?? client['clientCode'] as String?,
      shopAddress: shop['address'] as String?,
      contactName: shop['contact'] as String?,
      contactTel: shop['tel'] as String?,
      warrantyType: j['maintenanceType'] as String?,
      repairNote: j['maintenanceNote'] as String?,
      serviceTime: _parseTime(j['maintenanceAt'])?.toIso8601String(),
      shopLat: (shop['lat'] as num?)?.toDouble(),
      shopLng: (shop['lng'] as num?)?.toDouble(),
      region: _regionFrom(shop['region'] as String?),
    );
  }

  static DateTime? _parseTime(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toLocal() : null;

  static JobCategory _categoryFrom(String? v) => switch (v) {
    'urgent' => JobCategory.urgent,
    'booked_today' => JobCategory.bookedToday,
    'no_ma' => JobCategory.noMa,
    'booked_future' => JobCategory.bookedFuture,
    _ => JobCategory.normal,
  };

  static JobStatus _statusFrom(String? v) => switch (v) {
    'enRoute' => JobStatus.enRoute,
    'onSite' => JobStatus.onSite,
    'repairing' => JobStatus.repairing,
    'awaitingSign' => JobStatus.awaitingSign,
    'completed' => JobStatus.completed,
    _ => JobStatus.pending,
  };

  static ShopRegion _regionFrom(String? v) => switch (v) {
    'MO' => ShopRegion.mo,
    'HK' => ShopRegion.hk,
    _ => ShopRegion.mainland,
  };
}
