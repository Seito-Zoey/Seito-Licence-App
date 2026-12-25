import 'dart:async';

import '../../../../shared/error/failure.dart';
import '../../../../shared/geo/geo_utils.dart';
import '../../../../shared/logging/app_logger.dart';
import '../../../../shared/network/api_client.dart';
import '../../../../shared/network/api_exception.dart';
import '../../../../shared/network/job_event_gateway.dart';
import '../../../shop/domain/repositories/shop_repository.dart';
import '../../../shop/domain/usecases/resolve_job_shop_location.dart';
import '../../domain/entities/job.dart';
import '../../domain/entities/job_category.dart';
import '../../domain/entities/job_status.dart';
import '../../domain/repositories/jobs_repository.dart';

/// 真实实现：读服务端 `GET /jobs`（status=OPEN，归属按 token 推导）；
/// 负责人状态流转走 `PATCH /jobs/{jobNo}/staff-status`（app-api-guide §6；
/// `/sync/batch` 已停用 501）。
///
/// `submit`：完工也走 `staff-status`（status=COMPLETED），由后端判断
/// 该单是否走完并处理完工；`PATCH /jobs/{jobNo}/status` 属 Web 调试
/// 专用（guide §11.1）不碰。维修单数据 `record.submit` 仍未实现。
///
/// 过渡降级：服务端 `staff-status` 尚未实现 COMPLETED 迁移（DTO 白名单
/// 400100 / 迁移表 403102）——dev 阶段把这类「未实现」拒绝降级为本地
/// 完工，接口上线后该分支不再命中、自然走通。
class ApiJobsRepository implements JobsRepository {
  ApiJobsRepository(
    this._api, {
    JobEventSource? eventSource,
    AppLogger? logger,
    ShopRepository? shopRepository,
  }) : _eventSource = eventSource,
       _shopRepository = shopRepository,
       _logger = logger ?? const DevAppLogger() {
    // TODO(push): 服务端暂不按 assigneeId 过滤，任何设备都会收到全部事件；
    // 接入登录后应改为按 staffId 分房间投递。
    _eventSource?.events.listen((event) {
      // app-api-guide §5.3：事件只有 created/updated/reassigned/deleted
      // 四种（completed/cancelled 事件名不存在）；deleted 本地移除；
      // reassigned 按 from/toAssigneeId 判归属——事件全量广播，
      // 与我无关时整条忽略。其余类型统一靠刷新对齐。
      switch (event.type) {
        case 'job.completed':
          // 服务端驱动的完工：服务端已知，无需降级 pin
          _fallbackCompletedIds.remove(event.jobId);
          _markCompleted(event.jobId);
        case 'job.cancelled':
        case 'job.deleted':
          _removeJob(event.jobId);
        case 'job.reassigned':
          // 我是原负责人→移出列表；我是新负责人→重拉拉进来；
          // from/to 全缺（异常载荷）按可能相关保守重拉
          final me = staffId;
          final involved =
              me == null ||
              event.fromAssigneeId == me ||
              event.toAssigneeId == me ||
              (event.fromAssigneeId == null && event.toAssigneeId == null);
          if (!involved) return;
          if (me != null && event.fromAssigneeId == me) {
            _removeJob(event.jobId);
          }
      }
      _scheduleRefresh();
    });
    // 首次连接不重复拉（初始化已拉过）；断线重连后补拉一次
    _eventSource?.connection.listen((online) {
      if (!online) return;
      if (_hasConnected) _scheduleRefresh();
      _hasConnected = true;
    });
  }

  final ApiClient _api;
  final JobEventSource? _eventSource;
  final ShopRepository? _shopRepository;
  final AppLogger _logger;

  /// 当前登录员工的 staffId（= mn_staff.code）：会话建立后由 AuthBloc 同步注入。
  /// 仅用于 job.reassigned 事件归属过滤；列表归属由服务端按 token 推导，
  /// 不再作为查询参数下发（guide §6.1 参数白名单，多传即 400100）。
  String? staffId;
  bool _hasConnected = false;
  Timer? _refreshDebounce;
  bool _refreshInFlight = false;
  bool _refreshQueued = false;

  /// 合并 300ms 内的多条事件；刷新进行中则排队，完成后补拉一次。
  void _scheduleRefresh() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 300), _runRefresh);
  }

  Future<void> _runRefresh() async {
    if (_refreshInFlight) {
      _refreshQueued = true;
      return;
    }
    _refreshInFlight = true;
    try {
      await refresh();
    } on Object {
      // 静默失败：后续事件或手动刷新再试
    } finally {
      _refreshInFlight = false;
      if (_refreshQueued) {
        _refreshQueued = false;
        _scheduleRefresh();
      }
    }
  }

  final _changes = StreamController<List<Job>>.broadcast();
  List<Job> _cache = const [];

  /// shopCode → /location 权威坐标（会话级）：载荷坐标系不可信，
  /// 刷新时先落已解析值，避免卡片距离先跳回 GCJ-02 错值再被回写。
  final _resolvedCoords = <String, ({double lat, double lng})>{};

  Job _applyResolvedCoords(Job job) {
    final code = job.shopCode;
    final resolved = code == null ? null : _resolvedCoords[code];
    if (resolved == null) return job;
    return job.copyWith(
      shopLat: resolved.lat,
      shopLng: resolved.lng,
      shopCoordsVerified: true,
    );
  }

  @override
  Stream<List<Job>> watchTodayJobs() async* {
    yield _cache;
    yield* _changes.stream;
  }

  @override
  Future<List<Job>> fetchTodayJobs() async {
    final data = await _api.get(
      '/jobs',
      query: {'status': 'OPEN', 'limit': '200'},
    );
    final jobs = _parseList(data).map(_applyResolvedCoords).toList();
    // 服务端只回 OPEN：本地当天已完成的单并回列表（PRD P22 绿色卡片 +
    // 「今天已完成」计数），仅在进程内保留，重启后以服务端为准。
    // 过渡期补充：只有「降级完工」（服务端未感知）的单在仍回 OPEN 时
    // 钉住 completed；API 完工成功的单重回 OPEN 按合法重开处理，
    // 以服务端状态为准，不再被本地钉住。
    final serverIds = {for (final j in jobs) j.jobId};
    _cache = [
      for (final j in jobs)
        _fallbackCompletedIds.contains(j.jobId)
            ? j.copyWith(myStatus: JobStatus.completed)
            : j,
      ..._completedCache.where((c) => !serverIds.contains(c.jobId)),
    ];
    // 已移出 OPEN 的单 pin 失去意义（_completedCache 仍兜底在场），
    // 顺手清掉防集合无界增长
    _fallbackCompletedIds.removeWhere((id) => !serverIds.contains(id));
    _changes.add(_cache);
    // 载荷坐标签了 coordSystem 的单在 parse 阶段已归一 verified；
    // /location 只兜底未声明坐标系的老载荷（同源数据，解析成功即权威）
    unawaited(
      _resolveShopCoords(jobs.where((j) => !j.shopCoordsVerified).toList()),
    );
    return _cache;
  }

  Future<void> _resolveShopCoords(List<Job> jobs) async {
    final shopRepo = _shopRepository;
    if (shopRepo == null) return;
    final resolver = ResolveJobShopLocation(shopRepo, logger: _logger);
    try {
      final resolved = await Future.wait([for (final j in jobs) resolver(j)]);
      // 解析成功的记入会话表，后续拉单/详情在 parse 阶段即落权威值
      for (final r in resolved) {
        if (r.shopCoordsVerified &&
            r.shopCode != null &&
            r.shopLat != null &&
            r.shopLng != null) {
          _resolvedCoords[r.shopCode!] = (lat: r.shopLat!, lng: r.shopLng!);
        }
      }
      final byId = {for (final j in resolved) j.jobId: j};
      final next = <Job>[];
      var changed = false;
      for (final j in _cache) {
        final r = byId[j.jobId];
        if (r != null &&
            (r.shopLat != j.shopLat ||
                r.shopLng != j.shopLng ||
                r.shopCoordsVerified != j.shopCoordsVerified)) {
          changed = true;
          // 只回写坐标字段，不整条替换：resolve 是异步的，期间 myStatus
          // 可能已被 _patchStatus/depart 乐观更新过，整条替换会顶回旧快照
          next.add(
            j.copyWith(
              shopLat: r.shopLat,
              shopLng: r.shopLng,
              shopCoordsVerified: r.shopCoordsVerified,
            ),
          );
        } else {
          next.add(j);
        }
      }
      if (changed) {
        _cache = next;
        _changes.add(_cache);
      }
    } on Object catch (e) {
      _logger.warn('jobs.shop_coords_resolve_fail', {'error': '$e'});
    }
  }

  @override
  Future<void> refresh() => fetchTodayJobs();

  @override
  /// `GET /jobs/{jobNo}`：data 即工单本体（guide §6.2）。
  /// 404 归一为 null 并顺手从列表缓存移除（job.deleted 事件可能漏/乱序）。
  /// 本地完工单（completed 只落本地，服务端仍 OPEN）不回退状态——
  /// 返回与缓存都保留 completed，否则绿卡/详情按钮被服务端快照顶掉。
  Future<Job?> fetchJob(String jobId) async {
    try {
      final data = await _api.get('/jobs/$jobId');
      if (data is! Map<String, dynamic>) return null;
      final parsed = _parseJob(data);
      if (parsed == null) return null;
      final resolvedParsed = _applyResolvedCoords(parsed);
      final local = _cache
          .where((j) => j.jobId == resolvedParsed.jobId)
          .firstOrNull;
      // 与列表同一口径：只有降级完工（服务端未感知）的单才钉住
      // completed；API 完工/服务端快照一律以服务端为准
      final job = _fallbackCompletedIds.contains(resolvedParsed.jobId)
          ? resolvedParsed.copyWith(myStatus: JobStatus.completed)
          : resolvedParsed;
      // 与列表缓存对齐：已缓存的条目原地更新并广播
      if (local != null) {
        _cache = [for (final j in _cache) j.jobId == job.jobId ? job : j];
        _changes.add(_cache);
      }
      return job;
    } on ApiException catch (e) {
      if (e.failure.code == FailureCode.jobNotFound ||
          e.failure.code == FailureCode.notFound) {
        _removeJob(jobId);
        return null;
      }
      rethrow;
    }
  }

  @override
  /// EN_ROUTE 带出发坐标（预留字段：后端后续落 departedLat/Lng；
  /// 取不到定位时缺省不带，避免污染数据）
  Future<void> depart(String jobId, {double? lat, double? lng}) =>
      _setStaffStatus(
        jobId,
        'EN_ROUTE',
        // lat/lng 是 WGS-84：显式声明坐标系，服务端围栏按 point.coordSystem
        // 比对门店坐标（缺省会被当 GCJ-02，偏移 ~600m 误拒）
        extra: {'lat': ?lat, 'lng': ?lng, 'coordSystem': 'WGS84'},
        toStatus: JobStatus.enRoute,
      );

  @override
  Future<void> cancelDepart(String jobId) =>
      _setStaffStatus(jobId, 'PENDING', toStatus: JobStatus.pending);

  @override
  Future<void> arrive(String jobId, {double? lat, double? lng}) =>
      _setStaffStatus(
        jobId,
        'ON_SITE',
        extra: {'lat': ?lat, 'lng': ?lng, 'coordSystem': 'WGS84'},
        toStatus: JobStatus.onSite,
      );

  @override
  Future<void> cancelArrive(String jobId) =>
      _setStaffStatus(jobId, 'EN_ROUTE', toStatus: JobStatus.enRoute);

  @override
  /// 完工：`PATCH /jobs/{jobNo}/staff-status {status:COMPLETED}`——
  /// 后端按此判断该单是否走完并自行处理完工（可能要求维修记录
  /// 已齐才放行；服务端拒绝时 403102 原样上抛）。
  /// `PATCH /jobs/{jobNo}/status` 仍是 Web 调试专用不碰。
  Future<void> submit(String jobId) async {
    try {
      // 不带 toStatus：completed 不是「原地乐观更新」而是进 _completedCache
      // （服务端列表不回 OPEN 之外的单），走 _markCompleted 一条路径
      await _setStaffStatus(jobId, 'COMPLETED');
    } on ApiException catch (e) {
      // 服务端尚未实现 COMPLETED 迁移（400100 白名单 / 403102 迁移表 /
      // 501）→ dev 阶段降级本地完工；网络/会话/5xx 等真实错误照常上抛。
      // TODO(server): staff-status COMPLETED 上线后移除此降级
      // （连同 _fallbackCompletedIds 的 pin 分支）。
      if (!_completionFallbackCodes.contains(e.failure.code)) rethrow;
      _logger.warn('jobs.submit_local_only', {'jobId': jobId});
      // 服务端未感知这次完工：刷新仍在 OPEN 里回它时需要本地钉住
      _fallbackCompletedIds.add(jobId);
    }
    _markCompleted(jobId);
  }

  /// 「服务端还没实现 COMPLETED」的判定码——其余错误不降级。
  static const _completionFallbackCodes = {
    FailureCode.badRequest,
    FailureCode.illegalTransition,
    FailureCode.notImplemented,
  };

  /// PATCH /jobs/{id}/staff-status：服务端按「当前+目标」判迁移，
  /// 幂等（目标=当前 → 200）；非法迁移 403102、超围栏 403101（服务端暂关）。
  /// 信封错误码由 ApiClient 统一抛 ApiException。
  Future<void> _setStaffStatus(
    String jobId,
    String status, {
    Map<String, Object?> extra = const {},
    JobStatus? toStatus,
  }) async {
    // 先记入本地操作窗口：服务端会全量广播 job.updated 回推本机的改动，
    // 事件可能先于 patch 响应到达（WS 是独立通道）
    _recentLocalOps[jobId] = DateTime.now();
    await _api.patch(
      '/jobs/$jobId/staff-status',
      body: {'status': status, ...extra},
    );

    // 乐观更新：先本地落状态让卡片立刻反馈（前往途中/到場等）；
    // 服务端回读若有出入，由随后的刷新对齐。
    if (toStatus != null) _patchStatus(jobId, toStatus);
    _scheduleRefresh();
  }

  /// 本地保留的已完成单（服务端列表不含 COMPLETED）。
  final _completedCache = <Job>[];

  /// 经 dev 降级完工（服务端没记录这次完工）的 jobId：只有这些单
  /// 需要在服务端仍回 OPEN 时钉住 completed。API 完工成功的不 pin——
  /// 服务端是权威：仍回/重回 OPEN 说明被合法重开，以服务端状态为准。
  final _fallbackCompletedIds = <String>{};

  /// 本机刚写过的 jobId → 时间：服务端会把自己的改动广播回来（job.updated），
  /// 通知层用它抑制「自己改的单又弹变更提示」。
  final _recentLocalOps = <String, DateTime>{};

  /// 登出/会话失效时清空全部内存缓存：防止换账号登录后看到上一人的
  /// 工单列表/完成记录，同时取消挂起的防抖刷新（staffId 已空，重拉无意义）。
  void clearLocalState() {
    _refreshDebounce?.cancel();
    _recentLocalOps.clear();
    _completedCache.clear();
    _fallbackCompletedIds.clear();
    if (_cache.isEmpty) return;
    _cache = const [];
    _changes.add(_cache);
  }

  /// [jobId] 最近 [_selfOpWindow] 内是否有本机写操作。
  bool isRecentLocalOp(
    String jobId, {
    Duration window = const Duration(seconds: 10),
  }) {
    final now = DateTime.now();
    _recentLocalOps.removeWhere((_, t) => now.difference(t) > window);
    return _recentLocalOps.containsKey(jobId);
  }

  /// 完工：标记 completed 并移入保留列表，后续刷新不丢（PRD P22）。
  void _markCompleted(String jobId) {
    final job = _cache.where((j) => j.jobId == jobId).firstOrNull;
    if (job == null) return;
    final completed = job.copyWith(myStatus: JobStatus.completed);
    if (!_completedCache.any((j) => j.jobId == jobId)) {
      _completedCache.add(completed);
    }
    _cache = [for (final j in _cache) j.jobId == jobId ? completed : j];
    _changes.add(_cache);
  }

  /// 把某工单从缓存移除并广播（job.cancelled / job.reassigned 事件）。
  void _removeJob(String jobId) {
    if (!_cache.any((j) => j.jobId == jobId)) return;
    _completedCache.removeWhere((j) => j.jobId == jobId);
    _fallbackCompletedIds.remove(jobId);
    _cache = _cache.where((j) => j.jobId != jobId).toList(growable: false);
    _changes.add(_cache);
  }

  /// 把缓存里某工单的状态更新并广播；列表/统计页即时反映。
  void _patchStatus(String jobId, JobStatus status) {
    if (!_cache.any((j) => j.jobId == jobId)) return;
    _cache = [
      for (final j in _cache)
        j.jobId == jobId ? j.copyWith(myStatus: status) : j,
    ];
    _changes.add(_cache);
  }

  List<Job> _parseList(Object? data) {
    if (data is! Map<String, dynamic>) return const [];
    final rawJobs = data['jobs'];
    if (rawJobs is! List) return const [];

    return [
      for (final raw in rawJobs)
        if (raw is Map<String, dynamic>)
          // 单条坏记录不应拖垮整页列表
          ?_parseJob(raw),
    ];
  }

  /// 按 app-api-guide §2 的 JobDetail 字段类型解析：类型不符的字段按缺省
  /// 处理（`_str`/`_num` 返回 null），jobId 缺失的记录整条跳过。
  Job? _parseJob(Map<String, dynamic> json) {
    final shop = json['shop'] as Map<String, dynamic>? ?? const {};
    final assignee = json['assignee'] as Map<String, dynamic>? ?? const {};
    final client = json['client'] as Map<String, dynamic>? ?? const {};

    // jobId 是路由与状态迁移的唯一标识，缺失的记录没有渲染意义
    final jobId = _str(json['jobId']);
    if (jobId == null || jobId.isEmpty) {
      _logger.warn('jobs.parse_skip', {'reason': 'missing jobId'});
      return null;
    }

    final rawLat = _num(shop['lat']);
    final rawLng = _num(shop['lng']);
    final shopCoordSystem = _str(shop['coordSystem']);
    final normalizedCoords =
        rawLat != null && rawLng != null && shopCoordSystem == 'GCJ02'
        ? GeoUtils.gcj02ToWgs84(rawLat, rawLng)
        : (rawLat, rawLng);

    return Job(
      jobId: jobId,
      jobNo: _str(json['jobNo']) ?? '',
      shopName: _str(shop['name']) ?? '',
      problem: _str(json['problem']) ?? '',
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
      expectedArriveAt: _parseDate(json['expectedArriveAt']),
      assigneeName: _str(assignee['name']) ?? _str(assignee['nameEn']) ?? '',
      // createdByName：建单人（guide §6.1）
      createStaff: _str(json['createdByName']),
      category: _parseCategory(_str(json['category'])),
      // guide 未定义此字段；保留读取以便服务端日后下发，本地定位兜底
      distanceMeters: _num(json['distanceHintM'])?.toInt(),
      myStatus: _parseStatus(_str(json['myStatus'])),
      shopCode: _str(shop['shopCode']),
      clientCode: _str(shop['clientCode']) ?? _str(client['clientCode']),
      clientName: _str(client['name']),
      // shop.address1/2/3 不是地址分行，是语言变体——世通约定
      // 1=简体 2=繁体 3=英文（与 POS add_1/2/3 同口径，guide §2 原样下发），
      // 展示时按界面语言经 Job.shopAddressFor 选用
      shopAddress1: _str(shop['address1']),
      shopAddress2: _str(shop['address2']),
      shopAddress3: _str(shop['address3']),
      contactName: _str(shop['contact']),
      contactTel: _str(shop['tel']),
      warrantyType: _str(json['maintenanceType']),
      repairNote: _str(json['maintenanceNote']),
      serviceTime: _str(json['maintenanceAt']),
      // 载荷 shop.lat/lng 与 /shops/{code}/location 同源（li_app_shop_location）
      // 且带 coordSystem 声明——按声明归一 WGS-84 即权威，verified 直接成立；
      // 未声明坐标系的单仍等 ResolveJobShopLocation 用 /location 校验
      shopLat: normalizedCoords.$1,
      shopLng: normalizedCoords.$2,
      shopCoordsVerified:
          normalizedCoords.$1 != null &&
          normalizedCoords.$2 != null &&
          shopCoordSystem != null,
      region: _parseRegion(_str(shop['region'])),
      // 服务端按 arr_est_time 计算：仅预订前 1–60 分钟才有值（guide §6.1）
      bookingStartInMin: _num(json['bookingStartInMin'])?.toInt(),
    );
  }

  String? _str(Object? value) => value is String ? value : null;

  double? _num(Object? value) => value is num ? value.toDouble() : null;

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
