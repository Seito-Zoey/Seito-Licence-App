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

/// 401 回执触发的被动失效（互踢/02:00），由 API 层上报。
final class AuthSessionInvalidated extends AuthEvent {
  const AuthSessionInvalidated(this.reason);

  final SessionEndReason reason;

  @override
  List<Object?> get props => [reason];
}
