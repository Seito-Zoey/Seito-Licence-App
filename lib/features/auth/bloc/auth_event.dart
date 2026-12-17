import 'package:equatable/equatable.dart';

import '../domain/entities/session.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

/// 启动时恢复本地 session。
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// 点击「使用 Microsoft 帳戶 登入」。
final class AuthLoginSubmitted extends AuthEvent {
  const AuthLoginSubmitted();
}

/// OTP 等其他登录路径已拿到 session（repo 层已完成），转交全局状态。
final class AuthSessionEstablished extends AuthEvent {
  const AuthSessionEstablished(this.session);

  final Session session;

  @override
  List<Object?> get props => [session];
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

/// 被动失效（互踢/自然过期）：401101/401102 回执或 WS session.revoked 上报。
final class AuthSessionInvalidated extends AuthEvent {
  const AuthSessionInvalidated(this.reason);

  final SessionEndReason reason;

  @override
  List<Object?> get props => [reason];
}

/// 服务端拒绝本地 token（401100）：清本地会话回登录页，
/// 与互踢/定时过期不同，不弹失效页（app-api-guide §1.3）。
final class AuthTokenRejected extends AuthEvent {
  const AuthTokenRejected();
}
