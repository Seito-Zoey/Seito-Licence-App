import '../entities/repair_draft.dart';

/// 草稿持久化抽象（offline-first 写路径）。
/// 实现：`InMemoryDraftStore`（scaffold/测试）→ `DriftDraftStore`（sync 阶段）。
abstract interface class DraftStore {
  Future<RepairDraft?> load(String jobId);
  Future<void> save(RepairDraft draft);
  Future<void> clear(String jobId);
}
