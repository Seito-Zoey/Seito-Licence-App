import '../entities/repair_record.dart';

/// 已完成维修单的本地记录缓存（offline-first 读模型）。
/// 服务端 records 端点未落地前，提交成功的维修草稿转存于此，
/// P08/P09/P11 记录页读它；端点上线后改为本地与远端合并。
abstract interface class CompletedRecordsStore {
  /// 按 shopCode 追加一组记录（一次提交可能含多台硬件）。
  void addAll(String shopCode, List<RepairRecord> records);

  List<RepairRecord> forShop(String shopCode);

  List<RepairRecord> forSn(String sn);

  RepairRecord? byId(String recordId);
}
