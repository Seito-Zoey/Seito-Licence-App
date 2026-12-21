import 'package:equatable/equatable.dart';

/// 记录类型：SR 开头 = 現場單；RM 开头 = 遙控單（PRD P11「現場/遙控」两个 tab）。
enum RecordType { field, remote }

/// 维修/裝机记录（P08 最近 5 条、P11 最近 10 条共用；
/// P09 唯读详情页用 detail 字段）。
class RepairRecord extends Equatable {
  const RepairRecord({
    required this.recordId,
    required this.recordNo,
    required this.repairAt,
    required this.summary,
    this.hardwareName,
    this.modelNo,
    this.sn,
    this.problem,
    this.problemSet,
    this.problemCause,
    this.solution,
    this.remark,
  });

  final String recordId;

  /// 單號：SR300005（維修）/ RM300001（裝機）。
  final String recordNo;
  final DateTime repairAt;

  /// 維修內容摘要（列表卡片用）。
  final String summary;

  final String? hardwareName;
  final String? modelNo;
  final String? sn;

  // P09 五个唯读栏位
  final String? problem;
  final String? problemSet;
  final String? problemCause;
  final String? solution;
  final String? remark;

  RecordType get type =>
      recordNo.startsWith('RM') ? RecordType.remote : RecordType.field;

  @override
  List<Object?> get props => [recordId];
}
