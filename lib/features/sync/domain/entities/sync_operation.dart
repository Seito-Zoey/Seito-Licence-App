import 'package:equatable/equatable.dart';

/// outbox 单条操作：本地写路径的每次状态迁移对应一条 op，
/// 回网后逐条补传（/sync/batch 已停用：job.* 走 PATCH staff-status；submit 待 record.submit）。
enum SyncOpType {
  jobDepart,
  jobCancelDepart,
  jobArrive,
  jobCancelArrive,
  jobSubmit,
  photoUpload,
}

enum SyncOpStatus { pending, inFlight, failed }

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
