import 'package:equatable/equatable.dart';

/// 電郵 OTP 挑战（POST /auth/otp/send 回执，app-api-guide-new.md §1.3）。
/// devCode 仅 MOCK/联调环境下返回，真实后端永远为 null。
class OtpChallenge extends Equatable {
  const OtpChallenge({
    required this.staffCode,
    required this.emailMasked,
    required this.expiresAt,
    required this.resendAfterSec,
    this.devCode,
  });

  /// 规范化后的员工编号（staffId，已补零至 7 位）。
  final String staffCode;

  /// 服务端下发的脱敏邮箱（如 m***@seitopos.com）。
  final String emailMasked;

  /// 验证码过期时间（10 分钟有效）。
  final DateTime expiresAt;

  /// 重发冷却（秒，客户端节流；服务端不返回此字段）。
  final int resendAfterSec;

  /// MOCK 验证码：后端未接入时 UI 直接展示便于走通流程。
  final String? devCode;

  @override
  List<Object?> get props => [
    staffCode,
    emailMasked,
    expiresAt,
    resendAfterSec,
    devCode,
  ];
}
