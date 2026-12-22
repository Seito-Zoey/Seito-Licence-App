import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/repair/bloc/repair_draft_bloc.dart';
import 'package:seito_licence_app/features/repair/bloc/repair_draft_event.dart';
import 'package:seito_licence_app/features/repair/bloc/repair_draft_state.dart';
import 'package:seito_licence_app/features/repair/domain/entities/repair_draft.dart';
import 'package:seito_licence_app/features/repair/domain/repositories/draft_store.dart';
import 'package:seito_licence_app/features/shop/domain/entities/hardware.dart';

class _MemDraftStore implements DraftStore {
  final Map<String, RepairDraft> _data = {};

  @override
  Future<RepairDraft?> load(String jobId) async => _data[jobId];

  @override
  Future<void> save(RepairDraft draft) async => _data[draft.jobId] = draft;

  @override
  Future<void> clear(String jobId) async => _data.remove(jobId);
}

void main() {
  late RepairDraftBloc bloc;

  RepairDraftReady ready() => bloc.state as RepairDraftReady;

  Future<void> pump() => pumpEventQueue();

  setUp(() async {
    bloc = RepairDraftBloc(jobId: 'J1', draftStore: _MemDraftStore());
    bloc.add(const RepairDraftStarted());
    await bloc.stream.firstWhere((s) => s is RepairDraftReady);
  });

  tearDown(() => bloc.close());

  group('RepairHardwareAdded', () {
    const addSn1 = RepairHardwareAdded(
      sn: 'XD7R005035',
      modelNo: 'M1',
      name: 'Device 1',
      ownership: HardwareOwnership.customer,
    );

    test('正常入列，默认未完成且无相片', () async {
      bloc.add(addSn1);
      await pump();

      final hw = ready().draft.hardwares.single;
      expect(hw.sn, 'XD7R005035');
      expect(hw.finished, isFalse);
      expect(hw.photos, isEmpty);
    });

    test('同 SN 重复添加（含大小写差异）不重复入列', () async {
      bloc.add(addSn1);
      await pump();
      bloc.add(
        const RepairHardwareAdded(
          sn: 'xd7r005035',
          modelNo: 'M1',
          name: 'Device 1',
        ),
      );
      await pump();

      expect(ready().draft.hardwares, hasLength(1));
    });

    test('不同 SN 正常分别入列', () async {
      bloc.add(addSn1);
      await pump();
      bloc.add(
        const RepairHardwareAdded(
          sn: 'XD7R005036',
          modelNo: 'M2',
          name: 'Device 2',
        ),
      );
      await pump();

      expect(ready().draft.hardwares.map((h) => h.sn), [
        'XD7R005035',
        'XD7R005036',
      ]);
    });

    test('takeBackLend 生成已归还借机记录', () async {
      bloc.add(
        const RepairHardwareAdded(
          sn: 'SN9',
          modelNo: 'M',
          name: 'N',
          ownership: HardwareOwnership.seito,
          takeBackLend: true,
        ),
      );
      await pump();

      final lend = ready().draft.hardwares.single.lends.single;
      expect(lend.isReturned, isTrue);
      expect(lend.note, 'SN9');
    });
  });
}
