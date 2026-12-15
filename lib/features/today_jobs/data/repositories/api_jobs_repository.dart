import 'dart:async';

import '../../../../shared/network/api_client.dart';
import '../../domain/entities/job.dart';
import '../../domain/entities/job_category.dart';
import '../../domain/entities/job_status.dart';
import '../../domain/repositories/jobs_repository.dart';

/// 真实实现：读服务端 `/jobs/today` 与 `/jobs/{id}`。
///
/// 状态流转（depart / arrive / submit）在服务端走 `/sync/batch`，接口尚未实现，
/// 因此这里显式抛 [UnsupportedError]，避免静默失败。
class ApiJobsRepository implements JobsRepository {
  ApiJobsRepository(this._api);

  final ApiClient _api;
  final _changes = StreamController<List<Job>>.broadcast();
  List<Job> _cache = const [];

  @override
  Stream<List<Job>> watchTodayJobs() async* {
    yield _cache;
    yield* _changes.stream;
  }

  @override
  Future<List<Job>> fetchTodayJobs() async {
    final data = await _api.get('/jobs/today');
    final jobs = _parseList(data);
    _cache = jobs;
    _changes.add(jobs);
    return jobs;
  }

  @override
  Future<void> refresh() => fetchTodayJobs();

  @override
  Future<void> depart(String jobId) => _unsupported('job.depart');

  @override
  Future<void> cancelDepart(String jobId) => _unsupported('job.cancelDepart');

  @override
  Future<void> arrive(String jobId, {required double lat, required double lng}) =>
      _unsupported('job.arrive');

  @override
  Future<void> cancelArrive(String jobId) => _unsupported('job.cancelArrive');

  @override
  Future<void> submit(String jobId) => _unsupported('record.submit');

  Future<void> _unsupported(String op) => throw UnsupportedError(
    '$op 需要服务端 /sync/batch，接口未实现（docs/03-api-contract.md §4）',
  );

  List<Job> _parseList(Object? data) {
    if (data is! Map<String, dynamic>) return const [];
    final rawJobs = data['jobs'];
    if (rawJobs is! List) return const [];

    return rawJobs
        .whereType<Map<String, dynamic>>()
        .map(_parseJob)
        .toList(growable: false);
  }

  Job _parseJob(Map<String, dynamic> json) {
    final shop = json['shop'] as Map<String, dynamic>? ?? const {};
    final assignee = json['assignee'] as Map<String, dynamic>? ?? const {};

    return Job(
      jobId: json['jobId'] as String? ?? '',
      jobNo: json['jobNo'] as String? ?? '',
      shopName: shop['name'] as String? ?? '',
      problem: json['problem'] as String? ?? '',
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
      expectedArriveAt: _parseDate(json['expectedArriveAt']),
      assigneeName: assignee['name'] as String? ?? '',
      category: _parseCategory(json['category'] as String?),
      distanceMeters: (json['distanceHintM'] as num?)?.toInt(),
      myStatus: _parseStatus(json['myStatus'] as String?),
      clientCode: shop['clientCode'] as String?,
      shopAddress: shop['address'] as String?,
      contactName: shop['contact'] as String?,
      contactTel: shop['tel'] as String?,
      warrantyType: json['maintenanceType'] as String?,
      repairNote: json['maintenanceNote'] as String?,
      serviceTime: json['maintenanceAt'] as String?,
      shopLat: (shop['lat'] as num?)?.toDouble(),
      shopLng: (shop['lng'] as num?)?.toDouble(),
      region: _parseRegion(shop['region'] as String?),
    );
  }

  DateTime? _parseDate(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toLocal() : null;

  JobCategory _parseCategory(String? value) => switch (value) {
    'urgent' => JobCategory.urgent,
    'booked_today' => JobCategory.bookedToday,
    'no_ma' => JobCategory.noMa,
    'booked_future' => JobCategory.bookedFuture,
    _ => JobCategory.normal,
  };

  JobStatus _parseStatus(String? value) => switch (value) {
    'enRoute' => JobStatus.enRoute,
    'onSite' => JobStatus.onSite,
    'repairing' => JobStatus.repairing,
    'awaitingSign' => JobStatus.awaitingSign,
    'completed' => JobStatus.completed,
    _ => JobStatus.pending,
  };

  ShopRegion? _parseRegion(String? value) => switch (value) {
    'HK' => ShopRegion.hk,
    'MO' => ShopRegion.mo,
    'CN' => ShopRegion.mainland,
    _ => null,
  };
}
