import '../entities/hardware.dart';
import '../entities/part.dart';
import '../entities/repair_record.dart';

/// 店舖域数据源（P07-11）。实现：
/// - `FakeShopRepository`（MOCK）
/// - `HttpShopRepository`（GET /clients/:clientCode/hardware、/records、/parts/search）
abstract interface class ShopRepository {
  /// P07：店舖全部登记硬件。
  Future<List<ShopHardware>> fetchShopHardware(String clientCode);

  /// P08：按 SN 查最近 5 条硬件维修记录（找不到返回空列表）。
  Future<List<RepairRecord>> fetchRecordsBySn(String sn);

  /// P11：店舖最近 10 条维修/裝机记录（SR+RM 混排，客户端按 tab 过滤）。
  Future<List<RepairRecord>> fetchShopRecords(String clientCode);

  /// P09：单条记录详情（5 个唯读栏位）。
  Future<RepairRecord?> fetchRecordDetail(String recordId);

  /// P10：零件搜索（中英文名称模糊匹配），结果按最少存量升序。
  Future<List<Part>> searchParts(String query);
}
