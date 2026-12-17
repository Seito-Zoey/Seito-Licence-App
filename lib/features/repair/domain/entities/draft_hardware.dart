import 'package:equatable/equatable.dart';

import '../../../shop/domain/entities/hardware.dart';
import 'draft_photo.dart';

/// 已选零件（P19「選擇零件」区）。
class SelectedPart extends Equatable {
  const SelectedPart({
    required this.partNo,
    required this.nameZh,
    required this.nameEn,
    required this.qty,
  });

  final String partNo;
  final String nameZh;
  final String nameEn;
  final int qty;

  SelectedPart copyWith({int? qty}) => SelectedPart(
    partNo: partNo,
    nameZh: nameZh,
    nameEn: nameEn,
    qty: qty ?? this.qty,
  );

  @override
  List<Object?> get props => [partNo, qty];
}

/// 借机记录（P19「借機記錄」tab：借出日期/预计归还/状态）。
class LendRecord extends Equatable {
  const LendRecord({
    required this.lendId,
    required this.lentAt,
    required this.expectedReturnAt,
    this.returnedAt,
    this.note,
  });

  final String lendId;
  final DateTime lentAt;
  final DateTime expectedReturnAt;
  final DateTime? returnedAt;
  final String? note;

  bool get isReturned => returnedAt != null;

  @override
  List<Object?> get props => [lendId];
}

/// 维修草稿中的一件硬件：照片 4 类 + 问题 5 栏 + 零件/借机。
/// `finished` 为 per-hardware 状态机结果（未完→已完）。
class DraftHardware extends Equatable {
  const DraftHardware({
    required this.localId,
    required this.sn,
    required this.modelNo,
    required this.name,
    required this.ownership,
    required this.photos,
    required this.finished,
    this.problem,
    this.problemSet,
    this.problemCause,
    this.solution,
    this.remark,
    this.note,
    this.parts = const [],
    this.lends = const [],
  });

  final String localId;
  final String sn;
  final String modelNo;
  final String name;
  final HardwareOwnership ownership;

  /// category → 相片列表（保持添加顺序）。
  final Map<PhotoCategory, List<DraftPhoto>> photos;
  final bool finished;

  // P17/P18 五个问题栏
  final String? problem;
  final String? problemSet;
  final String? problemCause;
  final String? solution;
  final String? remark;

  /// P17「文字備註」（備註相片配套，与问题栏 Remark 独立）。
  final String? note;

  final List<SelectedPart> parts;
  final List<LendRecord> lends;

  /// 「維修完成」硬 Guard：機器 + 維修後 两类至少各一张（PRD *必須輸入）。
  bool get canFinish =>
      (photos[PhotoCategory.machine]?.isNotEmpty ?? false) &&
      (photos[PhotoCategory.after]?.isNotEmpty ?? false);

  DraftHardware copyWith({
    Map<PhotoCategory, List<DraftPhoto>>? photos,
    bool? finished,
    String? problem,
    String? problemSet,
    String? problemCause,
    String? solution,
    String? remark,
    String? note,
    List<SelectedPart>? parts,
    List<LendRecord>? lends,
  }) {
    return DraftHardware(
      localId: localId,
      sn: sn,
      modelNo: modelNo,
      name: name,
      ownership: ownership,
      photos: photos ?? this.photos,
      finished: finished ?? this.finished,
      problem: problem ?? this.problem,
      problemSet: problemSet ?? this.problemSet,
      problemCause: problemCause ?? this.problemCause,
      solution: solution ?? this.solution,
      remark: remark ?? this.remark,
      note: note ?? this.note,
      parts: parts ?? this.parts,
      lends: lends ?? this.lends,
    );
  }

  @override
  List<Object?> get props => [
    localId,
    photos,
    finished,
    problem,
    problemSet,
    note,
    parts,
    lends,
  ];
}
