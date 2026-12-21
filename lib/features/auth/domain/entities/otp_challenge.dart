import 'package:equatable/equatable.dart';

/// 電郵 OTP 挑战（POST /auth/otp/send 回执，app-api-guide-new.md §1.3）。
class OtpChallenge extends Equatable {
  const OtpChallenge({
    required this.staffCode,
    required this.emailMasked,
    required this.expiresAt,
    required this.resendAfterSec,
  });

  /// 规范化后的员工编号（staffId，已补零至 7 位）。
  final String staffCode;

  /// 服务端下发的脱敏邮箱（如 m***@seitopos.com）。
  final String emailMasked;

  /// 验证码过期时间（10 分钟有效）。
  final DateTime expiresAt;

  /// 重发冷却剩余秒数：由服务端 cooldownEndsAt 派生（缺省回退 60s）。
  final int resendAfterSec;

  @override
  List<Object?> get props => [staffCode, emailMasked, expiresAt, resendAfterSec];
}
