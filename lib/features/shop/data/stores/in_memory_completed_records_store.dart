import '../../domain/entities/repair_record.dart';
import '../../domain/repositories/completed_records_store.dart';

/// 进程内实现：重启后丢失（服务端 records 端点上线前够用）。
class InMemoryCompletedRecordsStore implements CompletedRecordsStore {
  final _byShop = <String, List<RepairRecord>>{};

  @override
  void addAll(String shopCode, List<RepairRecord> records) {
    if (records.isEmpty) return;
    _byShop.putIfAbsent(shopCode, () => []).addAll(records);
  }

  @override
  List<RepairRecord> forShop(String shopCode) =>
      List.unmodifiable(_byShop[shopCode] ?? const []);

  @override
  List<RepairRecord> forSn(String sn) => [
    for (final records in _byShop.values)
      for (final r in records)
        if (r.sn == sn) r,
  ];

  @override
  RepairRecord? byId(String recordId) => [
    for (final records in _byShop.values) ...records,
  ].where((r) => r.recordId == recordId).firstOrNull;
}
