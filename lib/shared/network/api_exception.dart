import '../error/failure.dart';

/// 网络层异常：把 HTTP/信封错误统一收敛成 FailureCode。
/// Bloc 只认 FailureCode，不认 HTTP status / 后端 code。
class ApiException implements Exception {
  const ApiException(this.failure, {this.traceId});

  final Failure failure;
  final String? traceId;

  /// 信封错误码 → FailureCode（对齐 server README 的错误码表）。
  /// 未列出的 4xx/5xx 兜底为 unknown/server，原始码经 [Failure.rawCode] 上抛。
  static FailureCode failureCodeFrom(int code) => switch (code) {
    400100 => FailureCode.badRequest,
    400101 => FailureCode.idempotentConflict,
    400102 => FailureCode.noEmailBound,
    401100 => FailureCode.unauthorized,
    401101 => FailureCode.sessionRevoked,
    401102 => FailureCode.sessionExpired,
    // 验证码错误码 HTTP 是 400，不是掉线，不能走清会话逻辑
    401103 => FailureCode.otpInvalid,
    401104 => FailureCode.otpExpired,
    401105 => FailureCode.otpAttemptsExceeded,
    403100 => FailureCode.forbidden,
    403101 => FailureCode.geofenceReject,
    403102 => FailureCode.illegalTransition,
    // 403103：工号状态不允许登录（离职/停职）→ 同 forbidden 提示联系管理员
    403103 => FailureCode.forbidden,
    404000 => FailureCode.notFound,
    404100 => FailureCode.jobNotFound,
    404101 || 404102 || 404103 || 404105 || 404106 || 404107 =>
      FailureCode.notFound,
    404104 => FailureCode.staffNotFound,
    409000 || 409101 => FailureCode.idempotentConflict,
    409100 => FailureCode.idempotentConflict,
    // 409 但非幂等：单设备登录冲突，弹确认框后带 force 重试
    409200 => FailureCode.sessionOccupied,
    413100 => FailureCode.fileTooLarge,
    415100 => FailureCode.unsupportedMediaType,
    429100 => FailureCode.rateLimited,
    // OTP 重发冷却（60s 窗口内再请求）：已发的码仍有效，
    // error data 带 retryAfterSec/cooldownEndsAt 供 UI 倒数
    429200 => FailureCode.rateLimited,
    // 501000：接口未实现（遗留数据迁移期）——不当服务端故障提示
    501000 => FailureCode.notImplemented,
    _ when code >= 400000 && code < 500000 => FailureCode.unknown,
    _ when code >= 500000 => FailureCode.server,
    _ => FailureCode.unknown,
  };

  @override
  String toString() => 'ApiException(${failure.code}, traceId: $traceId)';
}
