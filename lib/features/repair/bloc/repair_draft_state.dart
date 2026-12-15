import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../domain/entities/repair_draft.dart';

sealed class RepairDraftState extends Equatable {
  const RepairDraftState();
  @override
  List<Object?> get props => const [];
}

final class RepairDraftLoading extends RepairDraftState {
  const RepairDraftLoading();
}

/// 工作态：draft 为唯一事实源；`notice` 承载轻提示
/// （如照片不齐点了「維修完成」），view 用 SnackBar 消费一次。
final class RepairDraftReady extends RepairDraftState {
  const RepairDraftReady(this.draft, {this.notice});

  final RepairDraft draft;
  final Failure? notice;

  RepairDraftReady clearNotice() => RepairDraftReady(draft);

  @override
  List<Object?> get props => [draft, notice];
}

final class RepairDraftFailure extends RepairDraftState {
  const RepairDraftFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
