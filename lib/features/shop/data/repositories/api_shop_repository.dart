import '../../../../shared/network/api_client.dart';
import '../../domain/entities/hardware.dart';
import '../../domain/entities/part.dart';
import '../../domain/entities/repair_record.dart';
import '../../domain/repositories/shop_repository.dart';

/// 店舖域真实实现：目前只接零件搜索（服务端已具备），
/// 硬件 / 维修记录接口服务端尚未实现，显式抛 [UnsupportedError]。
class ApiShopRepository implements ShopRepository {
  ApiShopRepository(this._api);

  final ApiClient _api;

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

  @override
  Future<List<ShopHardware>> fetchShopHardware(String clientCode) =>
      _unsupported('GET /clients/{clientCode}/hardware');

  @override
  Future<List<RepairRecord>> fetchRecordsBySn(String sn) =>
      _unsupported('GET /hardware/by-sn/{sn}');

  @override
  Future<List<RepairRecord>> fetchShopRecords(String clientCode) =>
      _unsupported('GET /clients/{clientCode}/records');

  @override
  Future<RepairRecord?> fetchRecordDetail(String recordId) =>
      _unsupported('GET /records/{srNo}');

  Future<Never> _unsupported(String endpoint) => throw UnsupportedError(
    '$endpoint 服务端尚未实现（见 docs/HANDOFF.md §4）',
  );
}
