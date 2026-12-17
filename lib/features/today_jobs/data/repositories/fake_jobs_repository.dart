// MOCK DATA — 演示用假实现，接入真实接口时替换为 DriftJobsRepository。
import 'dart:async';

import '../../domain/entities/job.dart';
import '../../domain/entities/job_category.dart';
import '../../domain/entities/job_status.dart';
import '../../domain/repositories/jobs_repository.dart';

/// MOCK：内存态工单列表 + broadcast 流；depart/cancelDepart 改状态后
/// 推新值，模拟真实实现「本地库变更 → watch 推流」的行为。
class FakeJobsRepository implements JobsRepository {
  List<Job>? _cache;
  final _changes = StreamController<List<Job>>.broadcast();

  List<Job> get _jobs => _cache ??= _seed();

  List<Job> _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return [
      Job(
        jobId: 'J1',
        jobNo: '2610-01024',
        shopName: '稻香-尖沙咀店',
        problem: '輕觸電腦無法開機，按電源鍵無反應',
        createdAt: today.add(const Duration(hours: 9)),
        expectedArriveAt: null,
        assigneeName: 'Frankie Chan',
        createStaff: 'Frankie Chan',
        category: JobCategory.urgent,
        distanceMeters: 320,
        myStatus: JobStatus.pending,
        shopLat: 22.2988,
        shopLng: 114.1722,
        region: ShopRegion.hk,
      ),
      Job(
        jobId: 'J2',
        jobNo: '2610-01025',
        shopName: '稻香-尖沙咀店',
        problem: '廳面印機卡紙',
        createdAt: today.add(const Duration(hours: 9, minutes: 20)),
        expectedArriveAt: DateTime(now.year, now.month, now.day, 16),
        assigneeName: 'Frankie Chan',
        createStaff: 'Frankie Chan',
        category: JobCategory.bookedToday,
        distanceMeters: 340,
        myStatus: JobStatus.pending,
        shopLat: 22.2988,
        shopLng: 114.1722,
        region: ShopRegion.hk,
      ),
      Job(
        jobId: 'J3',
        jobNo: '2610-01026',
        shopName: '太興-旺角店',
        problem: '廚房印機列印斷線',
        createdAt: today.add(const Duration(hours: 10)),
        expectedArriveAt: null,
        assigneeName: 'Frankie Chan',
        createStaff: 'Frankie Chan',
        category: JobCategory.noMa,
        distanceMeters: 1200,
        myStatus: JobStatus.enRoute,
        shopLat: 22.3193,
        shopLng: 114.1694,
        region: ShopRegion.hk,
      ),
      Job(
        jobId: 'J4',
        jobNo: '2610-01027',
        shopName: '翠華-銅鑼灣店',
        problem: '收銀機讀不到紙',
        createdAt: today.add(const Duration(hours: 10, minutes: 30)),
        expectedArriveAt: today.add(const Duration(days: 2, hours: 15)),
        assigneeName: 'Frankie Chan',
        createStaff: 'Frankie Chan',
        category: JobCategory.bookedFuture,
        distanceMeters: 4800,
        myStatus: JobStatus.pending,
        shopLat: 22.2800,
        shopLng: 114.1830,
        region: ShopRegion.hk,
      ),
      Job(
        jobId: 'J5',
        jobNo: '2610-01028',
        shopName: '大家樂-中環店',
        problem: '顧客顯示屏花屏',
        createdAt: today.add(const Duration(hours: 11)),
        expectedArriveAt: null,
        assigneeName: 'Frankie Chan',
        createStaff: 'Frankie Chan',
        category: JobCategory.normal,
        distanceMeters: 2100,
        // MOCK：置 onSite 讓店舖/維修/簽署/交付深頁無 GPS 也可走通
        myStatus: JobStatus.onSite,
        shopLat: 22.2819,
        shopLng: 114.1580,
        region: ShopRegion.hk,
      ),
      Job(
        jobId: 'J6',
        jobNo: '2610-01023',
        shopName: '稻香-旺角店',
        problem: '輕觸電腦系統異常',
        createdAt: today.add(const Duration(hours: 8)),
        expectedArriveAt: null,
        assigneeName: 'Frankie Chan',
        createStaff: 'Frankie Chan',
        category: JobCategory.normal,
        distanceMeters: 950,
        myStatus: JobStatus.completed,
        shopLat: 22.3193,
        shopLng: 114.1694,
        region: ShopRegion.hk,
      ),
    ];
  }

  @override
  Stream<List<Job>> watchTodayJobs() async* {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    yield _jobs;
    yield* _changes.stream;
  }

  @override
  Future<List<Job>> fetchTodayJobs() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _jobs;
  }

  @override
  Future<void> refresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    _changes.add(_jobs);
  }

  @override
  Future<void> depart(String jobId) => _applyStatus(jobId, JobStatus.enRoute);

  @override
  Future<void> cancelDepart(String jobId) =>
      _applyStatus(jobId, JobStatus.pending);

  @override
  Future<void> arrive(
    String jobId, {
    required double lat,
    required double lng,
  }) => _applyStatus(jobId, JobStatus.onSite);

  @override
  Future<void> cancelArrive(String jobId) =>
      _applyStatus(jobId, JobStatus.enRoute);

  @override
  Future<void> submit(String jobId) => _applyStatus(jobId, JobStatus.completed);

  Future<void> _applyStatus(String jobId, JobStatus status) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _cache = [
      for (final j in _jobs)
        j.jobId == jobId ? j.copyWith(myStatus: status) : j,
    ];
    _changes.add(_cache!);
  }
}
