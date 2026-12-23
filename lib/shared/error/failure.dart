import 'package:equatable/equatable.dart';

/// 领域层错误码：Bloc / Domain 只传 code，不传文案；UI 层经 [FailureL10n] 映射到 ARB。
enum FailureCode {
  /// 设备未联网（connectivity 判定为 none）
  offline,

  /// 已联网但请求失败（连接被拒、DNS、未知网络错误）
  network,

  /// 请求超时（连接/发送/接收）
  timeout,
  badRequest,

  /// 员工未绑定邮箱（400102）：提示联系管理员
  noEmailBound,
  forbidden,

  /// 未登录 / token 失效（401100）：清本地会话回登录页
  unauthorized,
  sessionRevoked,
  sessionExpired,

  /// 验证码错误（401103）；过期/未申请（401104）；错误次数超限（401105）
  /// 注意三者 HTTP 状态是 400，不是掉线
  otpInvalid,
  otpExpired,
  otpAttemptsExceeded,

  /// 工号已有活跃会话（409200）：需用户确认后用 force=true 强制登录
  sessionOccupied,
  geofenceReject,
  jobReassigned,
  jobNotFound,

  /// 工号不存在（404104）
  staffNotFound,
  illegalTransition,
  requiredPhotoMissing,
  idempotentConflict,
  rateLimited,
  fileTooLarge,
  unsupportedMediaType,
  notFound,

  /// 接口尚未实现（501000）：提示功能未开放，不算服务端故障
  notImplemented,
  server,
  unknown,
}

class Failure extends Equatable {
  const Failure(
    this.code, {
    this.cause,
    this.rawCode,
    this.retryAfterSec,
    this.remainingAttempts,
  });

  final FailureCode code;
  final Object? cause;

  /// 原始信封错误码（如 403199），未识别码兜底时随文案展示便于报障。
  final int? rawCode;

  /// 服务端建议的重试等待秒数（429200 重发冷却等 error data 透传）；
  /// UI 用它起倒数，而不是盲等固定时长。
  final int? retryAfterSec;

  /// 剩余可尝试次数（401103 验证码错误的 error data 透传）；
  /// UI 拼进提示文案让用户知道还剩几次机会。
  final int? remainingAttempts;

  @override
  List<Object?> get props => [
    code,
    cause,
    rawCode,
    retryAfterSec,
    remainingAttempts,
  ];
}

class AppException implements Exception {
  const AppException(this.failure);

  final Failure failure;
}
