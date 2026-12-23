import '../../../../shared/error/failure.dart';
import '../../../../shared/geo/geo_utils.dart';
import '../../../../shared/network/api_client.dart';
import '../../../../shared/network/api_exception.dart';
import '../../domain/entities/hardware.dart';
import '../../domain/entities/part.dart';
import '../../domain/entities/repair_record.dart';
import '../../domain/entities/shop_location.dart';
import '../../domain/repositories/completed_records_store.dart';
import '../../domain/repositories/shop_repository.dart';

/// 店舖域真实实现：硬件清单 / SN 查询 / 店铺维修记录 / 零件搜索全走服务端
///（app-api-guide §7、§9）；本地已提交记录（`record.submit` 未落地的过渡）
/// 仍读 [CompletedRecordsStore] 并排在远端之前。
class ApiShopRepository implements ShopRepository {
  ApiShopRepository(this._api, this._records);

  final ApiClient _api;
  final CompletedRecordsStore _records;

  /// SN/店铺记录响应的缓存：P08 → P09 详情复用同一份数据，不再请求
  ///（guide §6：点进详情直接用同一份数据）。
  /// 上限 [_recordCacheCap] 条，超出按插入序逐出（LinkedHashMap FIFO），
  /// 防无界增长；每 SN ≤5 条，100 约覆盖最近 20 次查询。
  static const _recordCacheCap = 100;
  final _recordCache = <String, RepairRecord>{};

  @override
  Future<List<ShopHardware>> fetchShopHardware(String shopCode) async {
    final data = await _api.get(
      '/shops/$shopCode/hardware',
      query: {'limit': '100'},
    );
    if (data is! Map<String, dynamic>) return const [];
    final raw = data['hardware'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(_parseHardware)
        .toList(growable: false);
  }

  ShopHardware _parseHardware(Map<String, dynamic> json) {
    final model = json['model'] as Map<String, dynamic>? ?? const {};
    final type = json['equipmentType'] as Map<String, dynamic>? ?? const {};
    // 续保后的现时值优先（guide §6：与原始值可能不同）
    final scope =
        json['currentWarrantyScope'] as String? ??
        json['warrantyScope'] as String?;
    return ShopHardware(
      hardwareId: json['id'] as String? ?? '',
      name:
          type['nameZh'] as String? ??
          model['nameZh'] as String? ??
          model['code'] as String? ??
          '',
      modelNo: model['code'] as String? ?? '',
      sn: json['sn'] as String? ?? '',
      ownership: json['equipmentStatus'] == 'SEITO_EQUIPMENT'
          ? HardwareOwnership.seito
          : HardwareOwnership.customer,
      warrantyScope: scope == 'LABOUR_ONLY'
          ? WarrantyScope.labourOnly
          : WarrantyScope.partsAndLabour,
    );
  }

  /// P08：GET /hardware/{sn} 一次返回设备 + 最近 5 条维修记录（默认 limit=5）。
  /// 条数由服务端 payload 决定（客户端不截断）——
  /// TODO(records-limit): 端点支持 limit/分页参数后，P07 硬件记录
  /// 页透传 limit 显示更多历史；签名预留 fetchRecordsBySn(sn, {int? limit})
  /// 404101（SN 不存在）/响应畸形按契约归一为本地记录；本地已提交
  ///（服务端 records 写端点未落地）的记录排在远端之前。
  ///
  /// TODO(records): 写端点上线后必须去重——本地占位单的 recordNo 是
  /// `SR-{jobNo}`（submit_bloc 生成），与远端真 SR 号（SR300005）不一致，
  /// 现在 [...local, ...remote] 简单拼接会让同一张单显示两行。
  /// 去重键不能用 recordNo，需契约约定映射字段：远端记录回带 jobId，
  /// 或以 sn+jobId 推导；命中后丢弃本地占位，以远端为准。
  @override
  Future<List<RepairRecord>> fetchRecordsBySn(String sn) async {
    final local = _records.forSn(sn);
    final Map<String, dynamic> data;
    try {
      final raw = await _api.get('/hardware/$sn');
      data = raw is Map<String, dynamic> ? raw : const {};
    } on ApiException catch (e) {
      if (e.failure.code == FailureCode.notFound) return local;
      rethrow;
    }

    final raw = data['records'];
    if (raw is! List) return local;
    final remote = raw
        .whereType<Map<String, dynamic>>()
        .map(_parseRecord)
        .toList(growable: false);
    _recordCache.addAll({for (final r in remote) r.recordId: r});
    while (_recordCache.length > _recordCacheCap) {
      _recordCache.remove(_recordCache.keys.first);
    }
    return [...local, ...remote];
  }

  RepairRecord _parseRecord(Map<String, dynamic> json) {
    final srNo = json['srNo'] as String? ?? '';
    final problem = json['problem'] as String?;
    return RepairRecord(
      recordId: srNo,
      recordNo: srNo,
      repairAt:
          DateTime.tryParse(json['repairedAt'] as String? ?? '')?.toLocal() ??
          DateTime.fromMillisecondsSinceEpoch(0),
      summary: problem ?? json['solution'] as String? ?? '',
      sn: json['sn'] as String?,
      problem: problem,
      problemSet: json['problemSet'] as String?,
      problemCause: json['problemCause'] as String?,
      solution: json['solution'] as String?,
      remark: json['remark'] as String?,
    );
  }

  /// P11：GET /shops/{shopCode}/records（默认最近 10 条，取上限 50）。
  /// 本地已提交（record.submit 未落地的过渡产物）排在远端之前；
  /// 404107（门店不存在）归一为本地列表。远端返回不带 SN，
  /// 记录详情靠 [_recordCache] → fetchRecordDetail 零请求复用。
  @override
  Future<List<RepairRecord>> fetchShopRecords(String shopCode) async {
    final local = _records.forShop(shopCode);
    final Map<String, dynamic> data;
    try {
      final raw = await _api.get(
        '/shops/$shopCode/records',
        query: {'limit': '50'},
      );
      data = raw is Map<String, dynamic> ? raw : const {};
    } on ApiException catch (e) {
      if (e.failure.code == FailureCode.notFound) return local;
      rethrow;
    }

    final raw = data['records'];
    if (raw is! List) return local;
    final remote = raw
        .whereType<Map<String, dynamic>>()
        .map(_parseRecord)
        .toList(growable: false);
    _recordCache.addAll({for (final r in remote) r.recordId: r});
    while (_recordCache.length > _recordCacheCap) {
      _recordCache.remove(_recordCache.keys.first);
    }
    return [...local, ...remote];
  }

  @override
  Future<RepairRecord?> fetchRecordDetail(String recordId) =>
      Future.value(_recordCache[recordId] ?? _records.byId(recordId));

  @override
  Future<List<Part>> searchParts(String query, {String? modelCode}) async {
    final data = await _api.get(
      '/parts',
      query: {
        if (query.trim().isNotEmpty) 'kw': query.trim(),
        // 型号限定 → modelCode 参数（/models/{code}/parts 已删除，§9.5）
        'modelCode': ?modelCode,
        'sort': 'min_stock_desc',
      },
    );

    if (data is! Map<String, dynamic>) return const [];
    final raw = data['parts'];
    if (raw is! List) return const [];

    return raw
        .whereType<Map<String, dynamic>>()
        .map(_parsePart)
        .toList(growable: false);
  }

  Part _parsePart(Map<String, dynamic> json) => Part(
    partNo: json['code'] as String? ?? '',
    nameZh: json['nameZh'] as String? ?? '',
    nameEn: json['nameEn'] as String? ?? '',
    minStock: (json['minStock'] as num?)?.toInt() ?? 0,
    price: (json['price'] as num?)?.toDouble() ?? 0,
  );

  /// 门店坐标会话级缓存（含 null 结果）+ 并发去重：列表/详情/围栏
  /// 多处消费同一 shopCode，只打一次 /location。
  final _locCache = <String, ShopLocation?>{};
  final _locInflight = <String, Future<ShopLocation?>>{};

  /// P05/P06 店舖坐标（§7.2.1）：404107 归一 null；
  /// GCJ-02 转回 WGS-84 供围栏/距离（WGS-84 域）计算。
  @override
  Future<ShopLocation?> fetchShopLocation(String shopCode) {
    if (_locCache.containsKey(shopCode)) {
      return Future.value(_locCache[shopCode]);
    }
    // 顺序铁律：先写 _locCache 再摘 _locInflight（then → whenComplete 保序）——
    // 反过来会留一个「既不在飞行中也没缓存」的微小时窗，并发调用重复发请求
    return _locInflight.putIfAbsent(
      shopCode,
      () => _fetchShopLocation(shopCode)
          .then((loc) => _locCache[shopCode] = loc)
          .whenComplete(() => _locInflight.remove(shopCode)),
    );
  }

  Future<ShopLocation?> _fetchShopLocation(String shopCode) async {
    final Object? raw;
    try {
      raw = await _api.get('/shops/$shopCode/location');
    } on ApiException catch (e) {
      if (e.failure.code == FailureCode.notFound) return null;
      rethrow;
    }
    if (raw is! Map<String, dynamic>) return null;
    var lat = (raw['lat'] as num?)?.toDouble();
    var lng = (raw['lng'] as num?)?.toDouble();
    if (lat != null && lng != null && raw['coordSystem'] == 'GCJ02') {
      (lat, lng) = GeoUtils.gcj02ToWgs84(lat, lng);
    }
    return ShopLocation(
      lat: lat,
      lng: lng,
      accuracy: raw['accuracy'] as String?,
      coordSystem: raw['coordSystem'] as String?,
    );
  }
}
