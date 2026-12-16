import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../domain/entities/otp_challenge.dart';
import '../domain/entities/session.dart';

/// 電郵 OTP 登录两步流状态。
sealed class OtpLoginState extends Equatable {
  const OtpLoginState();

  @override
  List<Object?> get props => const [];
}

/// 第一步：输入 mn_staff.code（char(7)，提交时前缀补零）。
final class OtpEnteringEmail extends OtpLoginState {
  const OtpEnteringEmail({this.staffCode = ''});

  /// 上次输入的员工编号（失败后回显）。
  final String staffCode;

  @override
  List<Object?> get props => [staffCode];
}

/// 发码请求中。
final class OtpSending extends OtpLoginState {
  const OtpSending(this.staffCode);

  final String staffCode;

  @override
  List<Object?> get props => [staffCode];
}

/// 第二步：码已发出，等待输入。
final class OtpAwaitingCode extends OtpLoginState {
  const OtpAwaitingCode(this.challenge);

  final OtpChallenge challenge;

  @override
  List<Object?> get props => [challenge];
}

/// 验码请求中。
final class OtpVerifying extends OtpLoginState {
  const OtpVerifying(this.challenge);

  final OtpChallenge challenge;

  @override
  List<Object?> get props => [challenge];
}

/// 验码成功：携带 session，由 page 转交 AuthBloc。
final class OtpVerified extends OtpLoginState {
  const OtpVerified(this.session);

  final Session session;

  @override
  List<Object?> get props => [session];
}

/// 发码/验码失败（瞬时态，SnackBar 展示后回到上一步）。
final class OtpLoginFailed extends OtpLoginState {
  const OtpLoginFailed(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
