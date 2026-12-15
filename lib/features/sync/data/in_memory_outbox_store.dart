// MOCK — scaffold 内存实现；落 drift 后删除（见 OutboxStore 注释）。
import '../domain/entities/sync_operation.dart';
import '../domain/repositories/outbox_store.dart';

class InMemoryOutboxStore implements OutboxStore {
  final List<SyncOperation> _ops = [];

  @override
  Future<void> enqueue(SyncOperation op) async {
    final dup = _ops.any(
      (o) => o.opId == op.opId && o.status == SyncOpStatus.pending,
    );
    if (!dup) _ops.add(op);
  }

  @override
  Future<List<SyncOperation>> pending({int limit = 50}) async {
    final list =
        _ops
            .where(
              (o) =>
                  o.status == SyncOpStatus.pending ||
                  o.status == SyncOpStatus.failed,
            )
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list.take(limit).toList();
  }

  @override
  Future<void> markInFlight(Iterable<String> opIds) async =>
      _mark(opIds, SyncOpStatus.inFlight);

  @override
  Future<void> markSynced(Iterable<String> opIds) async {
    _ops.removeWhere((o) => opIds.contains(o.opId));
  }

  @override
  Future<void> markFailed(Iterable<String> opIds) async =>
      _mark(opIds, SyncOpStatus.failed, bumpRetry: true);

  @override
  Future<int> pendingCount() async => _ops
      .where(
        (o) =>
            o.status == SyncOpStatus.pending || o.status == SyncOpStatus.failed,
      )
      .length;

  void _mark(
    Iterable<String> opIds,
    SyncOpStatus status, {
    bool bumpRetry = false,
  }) {
    for (var i = 0; i < _ops.length; i++) {
      if (opIds.contains(_ops[i].opId)) {
        _ops[i] = _ops[i].copyWith(
          status: status,
          retryCount: bumpRetry ? _ops[i].retryCount + 1 : _ops[i].retryCount,
        );
      }
    }
  }
}
