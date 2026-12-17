import '../entities/repair_sheet.dart';

/// 工单 tab 数据源（P25/P26）。实现：
/// - `FakeOrdersRepository`（MOCK，10 张种子单）
/// - `ApiOrdersRepository`：GET /sheets/recent（服务端尚未实现）
abstract interface class OrdersRepository {
  /// 最近 10 张已完成维修单，由新至旧。
  Future<List<RepairSheet>> fetchRecentSheets({int limit = 10});
}
