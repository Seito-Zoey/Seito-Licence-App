import 'package:equatable/equatable.dart';

import 'draft_hardware.dart';
import 'special_fee.dart';

/// 维修草稿（P12-19 全流）：本地优先的唯一事实源。
/// 每次变更整体落 DraftStore；登出/02:00/闪退不丢，提交成功才清。
class RepairDraft extends Equatable {
  const RepairDraft({
    required this.jobId,
    this.hardwares = const [],
    this.fees = const [],
    this.startedAt,
    this.deliveryNoteNo,
    this.signeeName,
    this.signeeRole,
    this.signaturePath,
  });

  final String jobId;
  final List<DraftHardware> hardwares;
  final List<SpecialFee> fees;
  final DateTime? startedAt;

  /// P12「送貨單號碼」输入栏。
  final String? deliveryNoteNo;

  /// P12 客戶簽名欄 / P21 负责人姓名、岗位（提交时随单上传）。
  final String? signeeName;
  final String? signeeRole;

  /// P21 签名 PNG 本地路径（随单上传后清除）。
  final String? signaturePath;

  RepairDraft copyWith({
    List<DraftHardware>? hardwares,
    List<SpecialFee>? fees,
    DateTime? startedAt,
    String? deliveryNoteNo,
    String? signeeName,
    String? signeeRole,
    String? signaturePath,
  }) => RepairDraft(
    jobId: jobId,
    hardwares: hardwares ?? this.hardwares,
    fees: fees ?? this.fees,
    startedAt: startedAt ?? this.startedAt,
    deliveryNoteNo: deliveryNoteNo ?? this.deliveryNoteNo,
    signeeName: signeeName ?? this.signeeName,
    signeeRole: signeeRole ?? this.signeeRole,
    signaturePath: signaturePath ?? this.signaturePath,
  );

  /// 提交前置校验：≥1 件硬件且全部已完（P20 预览的进入条件）。
  bool get readyForPreview =>
      hardwares.isNotEmpty && hardwares.every((h) => h.finished);

  @override
  List<Object?> get props => [
    jobId,
    hardwares,
    fees,
    startedAt,
    deliveryNoteNo,
    signeeName,
    signeeRole,
    signaturePath,
  ];
}
