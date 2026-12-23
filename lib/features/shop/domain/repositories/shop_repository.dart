import '../entities/hardware.dart';
import '../entities/part.dart';
import '../entities/repair_record.dart';

/// 店舖域数据源（P07-11）。实现：`ApiShopRepository`
///（GET /shops/:shopCode/hardware、/shops/:shopCode/records、
/// /hardware/:sn、/parts；本地提交记录走 CompletedRecordsStore）。
abstract interface class ShopRepository {
  /// P07：店舖全部登记硬件。
  Future<List<ShopHardware>> fetchShopHardware(String shopCode);

  /// P08：按 SN 查最近 5 条硬件维修记录（SN 不存在或无记录返回空列表）。
  Future<List<RepairRecord>> fetchRecordsBySn(String sn);

  /// P11：店舖最近维修记录（远端 SR+RM 混排 + 本地未提交，客户端按 tab 过滤）。
  Future<List<RepairRecord>> fetchShopRecords(String shopCode);

  /// P09：单条记录详情（5 个唯读栏位）。
  Future<RepairRecord?> fetchRecordDetail(String recordId);

  /// P10：零件搜索（中英文名称模糊匹配），结果按最少存量升序。
  /// `modelCode` 非空 → 只回该型号合用零件（契约 /parts?modelCode=）。
  Future<List<Part>> searchParts(String query, {String? modelCode});
}
