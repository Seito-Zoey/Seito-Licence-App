import 'package:equatable/equatable.dart';

/// 推送业务类型（服务端 data payload 的 `type` 字段）。
enum PushType {
  /// 工单字段变更（改派负责人/改时间等）。
  jobUpdated,

  /// 工单转派给我。
  jobReassigned,

  /// 工单从我这里移走（转派他人/取消）。
  jobRemoved,

  unknown,
}

/// 解耦 FCM RemoteMessage 的领域消息。
class PushMessage extends Equatable {
  const PushMessage({
    required this.type,
    this.jobId,
    this.traceId,
    this.title,
    this.body,
  });

  final PushType type;
  final String? jobId;
  final String? traceId;
  final String? title;
  final String? body;

  static PushType parseType(String? raw) => switch (raw) {
    'job.updated' => PushType.jobUpdated,
    'job.reassigned' => PushType.jobReassigned,
    'job.removed' => PushType.jobRemoved,
    _ => PushType.unknown,
  };

  @override
  List<Object?> get props => [type, jobId, traceId];
}
