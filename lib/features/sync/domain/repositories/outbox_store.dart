import '../entities/sync_operation.dart';

/// outbox 队列持久化抽象。
/// 实现：`InMemoryOutboxStore`（scaffold）→ `DriftOutboxStore`（同步阶段落库）。
abstract interface class OutboxStore {
  /// 入队。opId 已存在且仍为 pending 时忽略（同事件防重复入队）。
  Future<void> enqueue(SyncOperation op);

  /// 待传批次（按 createdAt 升序，最多 [limit] 条）。
  Future<List<SyncOperation>> pending({int limit = 50});

  Future<void> markInFlight(Iterable<String> opIds);
  Future<void> markSynced(Iterable<String> opIds);
  Future<void> markFailed(Iterable<String> opIds);

  Future<int> pendingCount();
}
