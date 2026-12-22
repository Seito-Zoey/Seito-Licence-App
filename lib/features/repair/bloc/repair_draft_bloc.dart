import 'package:bloc/bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../domain/entities/draft_hardware.dart';
import '../domain/entities/draft_photo.dart';
import '../domain/entities/repair_draft.dart';
import '../domain/entities/special_fee.dart';
import '../domain/repositories/draft_store.dart';
import '../domain/state_machine/hardware_state_machine.dart';
import 'repair_draft_event.dart';
import 'repair_draft_state.dart';

/// P12-19 维修执行流：每个变更事件 → 新不可变 draft → autosave。
/// 草稿跨登出/02:00/闪退不丢；提交成功才由签名流程 clear。
class RepairDraftBloc extends Bloc<RepairDraftEvent, RepairDraftState> {
  RepairDraftBloc({
    required String jobId,
    required DraftStore draftStore,
    AppLogger? logger,
    Uuid? uuid,
  }) : _jobId = jobId,
       _store = draftStore,
       _logger = logger ?? const DevAppLogger(),
       _uuid = uuid ?? const Uuid(),
       super(const RepairDraftLoading()) {
    on<RepairDraftStarted>(_onStarted);
    on<RepairHardwareAdded>(_mutate(_addHardware));
    on<RepairHardwareRemoved>(_mutate(_removeHardware));
    on<RepairPhotoAdded>(_mutate(_addPhoto));
    on<RepairPhotoRemoved>(_mutate(_removePhoto));
    on<RepairProblemSaved>(_mutate(_saveProblem));
    on<RepairHardwareFinishRequested>(_onFinish);
    on<RepairFeeAdded>(_mutate(_addFee));
    on<RepairFeeRemoved>(_mutate(_removeFee));
    on<RepairPartAdded>(_mutate(_addPart));
    on<RepairPartRemoved>(_mutate(_removePart));
    on<RepairLendAdded>(_mutate(_addLend));
    on<RepairLendReturned>(_mutate(_returnLend));
    on<RepairSigneeChanged>(_mutate(_changeSignee));
    on<RepairDeliveryNoteChanged>(_mutate(_changeDeliveryNote));
    on<RepairNoteSaved>(_mutate(_saveNote));
  }

  final String _jobId;
  final DraftStore _store;
  final AppLogger _logger;
  final Uuid _uuid;

  RepairDraft get _draft => (state as RepairDraftReady).draft;

  Future<void> _onStarted(
    RepairDraftStarted event,
    Emitter<RepairDraftState> emit,
  ) async {
    emit(const RepairDraftLoading());
    try {
      final draft =
          await _store.load(_jobId) ??
          RepairDraft(jobId: _jobId, startedAt: DateTime.now());
      emit(RepairDraftReady(draft));
    } catch (e, st) {
      _logger.error('repair.draft_load_failed', {'jobId': _jobId}, e, st);
      emit(const RepairDraftFailure(Failure(FailureCode.unknown)));
    }
  }

  /// 通用变更管线：Ready → 新 draft → emit → autosave。
  void Function(E, Emitter<RepairDraftState>)
  _mutate<E extends RepairDraftEvent>(RepairDraft Function(E event) f) {
    return (event, emit) {
      if (state is! RepairDraftReady) return;
      final next = f(event);
      emit(RepairDraftReady(next));
      _autosave(next);
    };
  }

  Future<void> _autosave(RepairDraft draft) async {
    try {
      await _store.save(draft);
    } catch (e, st) {
      _logger.error('repair.autosave_failed', {'jobId': _jobId}, e, st);
    }
  }

  // ── handlers ─────────────────────────────────────────
  RepairDraft _addHardware(RepairHardwareAdded e) {
    // 边界：SN 已在清单中（大小写不敏感）→ 不重复入列；
    // UI 层另有重复提示，这里兜底保证清单不变量
    if (_draft.hardwares.any(
      (h) => h.sn.toLowerCase() == e.sn.toLowerCase(),
    )) {
      return _draft;
    }
    final now = DateTime.now();
    return _draft.copyWith(
      hardwares: [
        ..._draft.hardwares,
        DraftHardware(
          localId: _uuid.v4(),
          sn: e.sn,
          modelNo: e.modelNo,
          name: e.name,
          ownership: e.ownership,
          photos: const {},
          finished: false,
          lends: [
            // P14「收回借機」：登记为一条已归还的借机记录
            if (e.takeBackLend)
              LendRecord(
                lendId: _uuid.v4(),
                lentAt: now,
                expectedReturnAt: now,
                returnedAt: now,
                note: e.sn,
              ),
          ],
        ),
      ],
    );
  }

  RepairDraft _removeHardware(RepairHardwareRemoved e) => _draft.copyWith(
    hardwares: _draft.hardwares
        .where((h) => h.localId != e.hardwareLocalId)
        .toList(),
  );

  RepairDraft _addPhoto(RepairPhotoAdded e) =>
      _updateHardware(e.hardwareLocalId, (hw) {
        final list = [...(hw.photos[e.category] ?? const <DraftPhoto>[])];
        list.add(DraftPhoto(photoId: _uuid.v4(), localPath: e.localPath));
        return hw.copyWith(photos: {...hw.photos, e.category: list});
      });

  RepairDraft _removePhoto(RepairPhotoRemoved e) => _updateHardware(
    e.hardwareLocalId,
    (hw) {
      final photos = {
        for (final entry in hw.photos.entries)
          entry.key: entry.value.where((p) => p.photoId != e.photoId).toList(),
      };
      return hw.copyWith(photos: photos);
    },
  );

  RepairDraft _saveProblem(RepairProblemSaved e) => _updateHardware(
    e.hardwareLocalId,
    (hw) => hw.copyWith(
      problem: e.problem,
      problemSet: e.problemSet,
      problemCause: e.problemCause,
      solution: e.solution,
      remark: e.remark,
    ),
  );

  Future<void> _onFinish(
    RepairHardwareFinishRequested event,
    Emitter<RepairDraftState> emit,
  ) async {
    if (state is! RepairDraftReady) return;
    final hw = _draft.hardwares
        .where((h) => h.localId == event.hardwareLocalId)
        .firstOrNull;
    if (hw == null) return;
    try {
      final finished = HardwareStateMachine.finish(hw);
      final next = _updateHardware(hw.localId, (_) => finished);
      _logger.info('repair.hardware_finished', {'jobId': _jobId, 'sn': hw.sn});
      emit(RepairDraftReady(next));
      _autosave(next);
    } on IllegalHardwareTransition catch (e) {
      _logger.warn('repair.finish_rejected', {
        'jobId': _jobId,
        'reason': e.reason,
      });
      emit(
        RepairDraftReady(
          _draft,
          notice: const Failure(FailureCode.requiredPhotoMissing),
        ),
      );
    }
  }

  RepairDraft _addFee(RepairFeeAdded e) => _draft.copyWith(
    fees: [
      ..._draft.fees,
      SpecialFee(feeId: _uuid.v4(), category: e.category, amount: e.amount),
    ],
  );

  RepairDraft _removeFee(RepairFeeRemoved e) => _draft.copyWith(
    fees: _draft.fees.where((f) => f.feeId != e.feeId).toList(),
  );

  RepairDraft _addPart(RepairPartAdded e) =>
      _updateHardware(e.hardwareLocalId, (hw) {
        // 同 partNo 合并数量
        final idx = hw.parts.indexWhere((p) => p.partNo == e.part.partNo);
        if (idx >= 0) {
          final parts = [...hw.parts];
          parts[idx] = parts[idx].copyWith(qty: parts[idx].qty + e.part.qty);
          return hw.copyWith(parts: parts);
        }
        return hw.copyWith(parts: [...hw.parts, e.part]);
      });

  RepairDraft _removePart(RepairPartRemoved e) => _updateHardware(
    e.hardwareLocalId,
    (hw) => hw.copyWith(
      parts: hw.parts.where((p) => p.partNo != e.partNo).toList(),
    ),
  );

  RepairDraft _addLend(RepairLendAdded e) => _updateHardware(
    e.hardwareLocalId,
    (hw) => hw.copyWith(lends: [...hw.lends, e.lend]),
  );

  RepairDraft _returnLend(RepairLendReturned e) => _updateHardware(
    e.hardwareLocalId,
    (hw) => hw.copyWith(
      lends: [
        for (final l in hw.lends)
          l.lendId == e.lendId
              ? LendRecord(
                  lendId: l.lendId,
                  lentAt: l.lentAt,
                  expectedReturnAt: l.expectedReturnAt,
                  returnedAt: DateTime.now(),
                  note: l.note,
                )
              : l,
      ],
    ),
  );

  RepairDraft _changeDeliveryNote(RepairDeliveryNoteChanged e) =>
      _draft.copyWith(deliveryNoteNo: e.deliveryNoteNo);

  RepairDraft _saveNote(RepairNoteSaved e) =>
      _updateHardware(e.hardwareLocalId, (hw) => hw.copyWith(note: e.note));

  RepairDraft _changeSignee(RepairSigneeChanged e) => _draft.copyWith(
    signeeName: e.name ?? _draft.signeeName,
    signeeRole: e.role ?? _draft.signeeRole,
    signaturePath: e.signaturePath ?? _draft.signaturePath,
  );

  RepairDraft _updateHardware(
    String localId,
    DraftHardware Function(DraftHardware) f,
  ) {
    return _draft.copyWith(
      hardwares: [
        for (final h in _draft.hardwares) h.localId == localId ? f(h) : h,
      ],
    );
  }
}
