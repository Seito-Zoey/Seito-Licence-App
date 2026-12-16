import 'package:equatable/equatable.dart';

/// outbox 单条操作：本地写路径的每次状态迁移对应一条 op，
/// 回网后按 opId 幂等批量补传 POST /sync/batch（docs/03 §4）。
enum SyncOpType {
  jobDepart,
  jobCancelDepart,
  jobArrive,
  jobCancelArrive,
  jobSubmit,
  photoUpload,
}

enum SyncOpStatus { pending, inFlight, failed }

/// POST /sync/batch 的 `type` 线名（api-reference §6）。
extension SyncOpTypeWireName on SyncOpType {
  String get wireName => switch (this) {
    SyncOpType.jobDepart => 'job.depart',
    SyncOpType.jobCancelDepart => 'job.cancel_depart',
    SyncOpType.jobArrive => 'job.arrive',
    SyncOpType.jobCancelArrive => 'job.cancel_arrive',
    SyncOpType.jobSubmit => 'job.submit',
    SyncOpType.photoUpload => 'photo.upload',
  };
}

class SyncOperation extends Equatable {
  const SyncOperation({
    required this.opId,
    required this.type,
    required this.jobId,
    required this.payload,
    required this.createdAt,
    this.status = SyncOpStatus.pending,
    this.retryCount = 0,
  });

  /// 客户端 uuid；服务端按 opId 去重（重复提交安全）。
  final String opId;
  final SyncOpType type;
  final String jobId;
  final Map<String, Object?> payload;
  final DateTime createdAt;
  final SyncOpStatus status;
  final int retryCount;

  SyncOperation copyWith({SyncOpStatus? status, int? retryCount}) =>
      SyncOperation(
        opId: opId,
        type: type,
        jobId: jobId,
        payload: payload,
        createdAt: createdAt,
        status: status ?? this.status,
        retryCount: retryCount ?? this.retryCount,
      );

  @override
  List<Object?> get props => [opId, type, jobId, status];
}
