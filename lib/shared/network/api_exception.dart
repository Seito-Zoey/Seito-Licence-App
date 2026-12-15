import '../error/failure.dart';

/// 网络层异常：把 HTTP/信封错误统一收敛成 FailureCode。
/// Bloc 只认 FailureCode，不认 HTTP status / 后端 code。
class ApiException implements Exception {
  const ApiException(this.failure, {this.traceId});

  final Failure failure;
  final String? traceId;

  /// 信封错误码 → FailureCode（docs/03-api-contract.md §1.2）。
  /// 未列出的 4xx/5xx 兜底为 unknown/server，原始码经 [Failure.rawCode] 上抛。
  static FailureCode failureCodeFrom(int code) => switch (code) {
    400100 => FailureCode.badRequest,
    400101 => FailureCode.idempotentConflict,
    401100 => FailureCode.unauthorized,
    401101 => FailureCode.sessionRevoked,
    401102 => FailureCode.sessionExpired,
    403100 => FailureCode.jobReassigned,
    403101 => FailureCode.geofenceReject,
    403102 => FailureCode.illegalTransition,
    404100 => FailureCode.jobNotFound,
    404101 || 404102 => FailureCode.notFound,
    409100 => FailureCode.idempotentConflict,
    _ when code >= 400000 && code < 500000 => FailureCode.unknown,
    _ when code >= 500000 => FailureCode.server,
    _ => FailureCode.unknown,
  };

  @override
  String toString() => 'ApiException(${failure.code}, traceId: $traceId)';
}
