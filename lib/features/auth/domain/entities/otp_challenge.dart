import 'package:equatable/equatable.dart';

/// 電郵 OTP 挑战（POST /auth/otp/send 回执）。
/// devCode 仅 MOCK/联调环境下返回，真实后端永远为 null。
class OtpChallenge extends Equatable {
  const OtpChallenge({
    required this.staffCode,
    required this.email,
    required this.ttlSec,
    required this.resendAfterSec,
    this.devCode,
  });

  /// 规范化后的 mn_staff.code（已补零至 7 位）。
  final String staffCode;

  /// 目标 mn_staff.email（服务端可脱敏，如 f***@seito.com.hk）。
  final String email;

  /// 验证码有效期（秒）。
  final int ttlSec;

  /// 重发冷却（秒）。
  final int resendAfterSec;

  /// MOCK 验证码：后端未接入时 UI 直接展示便于走通流程。
  final String? devCode;

  @override
  List<Object?> get props => [
    staffCode,
    email,
    ttlSec,
    resendAfterSec,
    devCode,
  ];
}
