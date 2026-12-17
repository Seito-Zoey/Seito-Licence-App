import 'package:equatable/equatable.dart';

import '../../../repair/domain/entities/special_fee.dart';

/// P25/P26 已交付維修單（SR 單號）：唯讀快照，資料在簽署提交時由服务端落檔。
class RepairSheet extends Equatable {
  const RepairSheet({
    required this.sheetNo,
    required this.clientName,
    required this.repairDate,
    required this.hardwares,
    required this.fees,
    this.arrivedAt,
    this.leftAt,
    this.staffName,
    this.signeeName,
    this.signeeRole,
    this.signatureUrl,
  });

  /// SR 單號（如 SR300011）。
  final String sheetNo;
  final String clientName;
  final DateTime repairDate;
  final DateTime? arrivedAt;
  final DateTime? leftAt;
  final String? staffName;

  final List<SheetHardware> hardwares;
  final List<SpecialFee> fees;

  final String? signeeName;
  final String? signeeRole;
  final String? signatureUrl;

  @override
  List<Object?> get props => [sheetNo];
}

/// 维修单里的单台设备：型号、SN + 5 个問題欄位（PRD P24 不含相片）。
class SheetHardware extends Equatable {
  const SheetHardware({
    required this.modelNo,
    required this.sn,
    this.name,
    this.problem,
    this.problemSet,
    this.problemCause,
    this.solution,
    this.remark,
  });

  final String modelNo;
  final String sn;
  final String? name;
  final String? problem;
  final String? problemSet;
  final String? problemCause;
  final String? solution;
  final String? remark;

  @override
  List<Object?> get props => [modelNo, sn];
}
