import 'package:equatable/equatable.dart';

import '../../shop/domain/entities/hardware.dart';
import '../domain/entities/draft_hardware.dart';
import '../domain/entities/draft_photo.dart';
import '../domain/entities/special_fee.dart';

sealed class RepairDraftEvent extends Equatable {
  const RepairDraftEvent();
  @override
  List<Object?> get props => const [];
}

/// 进入维修流：从 DraftStore 恢复草稿（没有则新建空草稿）。
final class RepairDraftStarted extends RepairDraftEvent {
  const RepairDraftStarted();
}

/// P13：拍照识别 SN 后「記錄到硬件清單」（默认红色「未完」）。
/// [takeBackLend]：P14 Seito Equipment 专用画面选择「收回借機」时
/// 附带生成一条已归还的借机记录。
final class RepairHardwareAdded extends RepairDraftEvent {
  const RepairHardwareAdded({
    required this.sn,
    required this.modelNo,
    required this.name,
    this.ownership = HardwareOwnership.customer,
    this.takeBackLend = false,
  });

  final String sn;
  final String modelNo;
  final String name;
  final HardwareOwnership ownership;
  final bool takeBackLend;

  @override
  List<Object?> get props => [sn, modelNo, name, ownership, takeBackLend];
}

/// P12「送貨單號碼」栏输入。
final class RepairDeliveryNoteChanged extends RepairDraftEvent {
  const RepairDeliveryNoteChanged(this.deliveryNoteNo);

  final String deliveryNoteNo;

  @override
  List<Object?> get props => [deliveryNoteNo];
}

/// 「取消維修」：移除该硬件及其草稿内容。
final class RepairHardwareRemoved extends RepairDraftEvent {
  const RepairHardwareRemoved(this.hardwareLocalId);

  final String hardwareLocalId;

  @override
  List<Object?> get props => [hardwareLocalId];
}

/// 拍照/相簿选取后加入对应类别。
final class RepairPhotoAdded extends RepairDraftEvent {
  const RepairPhotoAdded({
    required this.hardwareLocalId,
    required this.category,
    required this.localPath,
  });

  final String hardwareLocalId;
  final PhotoCategory category;
  final String localPath;

  @override
  List<Object?> get props => [hardwareLocalId, category, localPath];
}

/// 长按缩图确认删除。
final class RepairPhotoRemoved extends RepairDraftEvent {
  const RepairPhotoRemoved({
    required this.hardwareLocalId,
    required this.photoId,
  });

  final String hardwareLocalId;
  final String photoId;

  @override
  List<Object?> get props => [hardwareLocalId, photoId];
}

/// P17/P18「記錄問題」：保存当前硬件的 5 个问题栏。
final class RepairProblemSaved extends RepairDraftEvent {
  const RepairProblemSaved({
    required this.hardwareLocalId,
    this.problem,
    this.problemSet,
    this.problemCause,
    this.solution,
    this.remark,
  });

  final String hardwareLocalId;
  final String? problem;
  final String? problemSet;
  final String? problemCause;
  final String? solution;
  final String? remark;

  @override
  List<Object?> get props => [
    hardwareLocalId,
    problem,
    problemSet,
    problemCause,
    solution,
    remark,
  ];
}

/// P17「儲存備註」：備註相片区的文字備註。
final class RepairNoteSaved extends RepairDraftEvent {
  const RepairNoteSaved({required this.hardwareLocalId, required this.note});

  final String hardwareLocalId;
  final String note;

  @override
  List<Object?> get props => [hardwareLocalId, note];
}

/// 「維修完成」：状态机校验（機器+維修後照片齐全）→ 已完。
final class RepairHardwareFinishRequested extends RepairDraftEvent {
  const RepairHardwareFinishRequested(this.hardwareLocalId);

  final String hardwareLocalId;

  @override
  List<Object?> get props => [hardwareLocalId];
}

/// P12「+ 新增費用」。
final class RepairFeeAdded extends RepairDraftEvent {
  const RepairFeeAdded({required this.category, required this.amount});

  final FeeCategory category;
  final double amount;

  @override
  List<Object?> get props => [category, amount];
}

final class RepairFeeRemoved extends RepairDraftEvent {
  const RepairFeeRemoved(this.feeId);

  final String feeId;

  @override
  List<Object?> get props => [feeId];
}

/// P19「+ 添加零件」确认后挂到当前硬件。
final class RepairPartAdded extends RepairDraftEvent {
  const RepairPartAdded({required this.hardwareLocalId, required this.part});

  final String hardwareLocalId;
  final SelectedPart part;

  @override
  List<Object?> get props => [hardwareLocalId, part];
}

/// P19「取消零件」。
final class RepairPartRemoved extends RepairDraftEvent {
  const RepairPartRemoved({
    required this.hardwareLocalId,
    required this.partNo,
  });

  final String hardwareLocalId;
  final String partNo;

  @override
  List<Object?> get props => [hardwareLocalId, partNo];
}

/// P14/P19 借机登记（收回借機/添加借機）。
final class RepairLendAdded extends RepairDraftEvent {
  const RepairLendAdded({required this.hardwareLocalId, required this.lend});

  final String hardwareLocalId;
  final LendRecord lend;

  @override
  List<Object?> get props => [hardwareLocalId, lend];
}

/// 收回客户機器/归还借機。
final class RepairLendReturned extends RepairDraftEvent {
  const RepairLendReturned({
    required this.hardwareLocalId,
    required this.lendId,
  });

  final String hardwareLocalId;
  final String lendId;

  @override
  List<Object?> get props => [hardwareLocalId, lendId];
}

/// P12 客戶簽名欄 / P21 负责人姓名、岗位、签名图。
final class RepairSigneeChanged extends RepairDraftEvent {
  const RepairSigneeChanged({this.name, this.role, this.signaturePath});

  final String? name;
  final String? role;
  final String? signaturePath;

  @override
  List<Object?> get props => [name, role, signaturePath];
}
