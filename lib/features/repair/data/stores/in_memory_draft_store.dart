// MOCK DATA — 进程内存实现；sync 阶段替换为 DriftDraftStore。
import '../../domain/entities/repair_draft.dart';
import '../../domain/repositories/draft_store.dart';

class InMemoryDraftStore implements DraftStore {
  final Map<String, RepairDraft> _drafts = {};

  @override
  Future<RepairDraft?> load(String jobId) async => _drafts[jobId];

  @override
  Future<void> save(RepairDraft draft) async {
    _drafts[draft.jobId] = draft;
  }

  @override
  Future<void> clear(String jobId) async {
    _drafts.remove(jobId);
  }
}
