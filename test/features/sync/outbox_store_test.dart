import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/sync/data/in_memory_outbox_store.dart';
import 'package:seito_licence_app/features/sync/domain/entities/sync_operation.dart';

void main() {
  SyncOperation op(String id,
          {int minute = 0, SyncOpType type = SyncOpType.jobArrive}) =>
      SyncOperation(
        opId: id,
        type: type,
        jobId: 'J1',
        payload: const {},
        createdAt: DateTime(2026, 1, 1, 9, minute),
      );

  group('InMemoryOutboxStore', () {
    test('enqueue dedups same pending opId', () async {
      final store = InMemoryOutboxStore();
      await store.enqueue(op('a'));
      await store.enqueue(op('a'));
      expect(await store.pendingCount(), 1);
    });

    test('pending returns ascending createdAt, capped by limit',
        () async {
      final store = InMemoryOutboxStore();
      await store.enqueue(op('b', minute: 5));
      await store.enqueue(op('a', minute: 1));
      await store.enqueue(op('c', minute: 9));
      final list = await store.pending(limit: 2);
      expect(list.map((o) => o.opId).toList(), ['a', 'b']);
    });

    test('markSynced removes ops; markFailed keeps retryable',
        () async {
      final store = InMemoryOutboxStore();
      await store.enqueue(op('a'));
      await store.enqueue(op('b'));
      await store.markInFlight(['a', 'b']);
      await store.markFailed(['a']);
      await store.markSynced(['b']);
      final left = await store.pending();
      expect(left.map((o) => o.opId).toList(), ['a']);
      expect(left.single.retryCount, 1);
      expect(await store.pendingCount(), 1);
    });
  });
}
