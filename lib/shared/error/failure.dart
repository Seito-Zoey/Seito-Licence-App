import 'package:equatable/equatable.dart';

/// 领域层错误码：Bloc / Domain 只传 code，不传文案；UI 层经 [FailureL10n] 映射到 ARB。
enum FailureCode {
  network,
  badRequest,
  unauthorized,
  sessionRevoked,
  sessionExpired,
  geofenceReject,
  jobReassigned,
  jobNotFound,
  illegalTransition,
  requiredPhotoMissing,
  idempotentConflict,
  notFound,
  server,
  unknown,
}

class Failure extends Equatable {
  const Failure(this.code, {this.cause, this.rawCode});

  final FailureCode code;
  final Object? cause;

  /// 原始信封错误码（如 403199），未识别码兜底时随文案展示便于报障。
  final int? rawCode;

  @override
  List<Object?> get props => [code, cause, rawCode];
}

class AppException implements Exception {
  const AppException(this.failure);

  final Failure failure;
}
