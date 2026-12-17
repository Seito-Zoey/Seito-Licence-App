import '../../../../shared/network/api_client.dart';
import '../../domain/entities/hardware.dart';
import '../../domain/entities/part.dart';
import '../../domain/entities/repair_record.dart';
import '../../domain/repositories/completed_records_store.dart';
import '../../domain/repositories/shop_repository.dart';

/// 店舖域真实实现：硬件清单与零件搜索走服务端（app-api-guide §6-7）；
/// 维修记录端点服务端尚未实现，读 [CompletedRecordsStore] 本地提交缓存。
class ApiShopRepository implements ShopRepository {
  ApiShopRepository(this._api, this._records);

  final ApiClient _api;
  final CompletedRecordsStore _records;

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

  // TODO(records): GET /shops/{shopCode}/records、/hardware/by-sn/{sn} 的
  // 维修记录部分服务端尚未实现；先用本地提交缓存，端点上线后改远端+本地合并。
  @override
  Future<List<RepairRecord>> fetchRecordsBySn(String sn) =>
      Future.value(_records.forSn(sn));

  @override
  Future<List<RepairRecord>> fetchShopRecords(String shopCode) =>
      Future.value(_records.forShop(shopCode));

  @override
  Future<RepairRecord?> fetchRecordDetail(String recordId) =>
      Future.value(_records.byId(recordId));

  @override
  Future<List<Part>> searchParts(String query) async {
    final data = await _api.get(
      '/parts',
      query: {
        if (query.trim().isNotEmpty) 'kw': query.trim(),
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
}
