import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../domain/entities/session.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const [];
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

/// 启动后正在恢复本地 session。
final class AuthCheckInProgress extends AuthState {
  const AuthCheckInProgress();
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

final class AuthSubmitInProgress extends AuthState {
  const AuthSubmitInProgress();
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.session);

  final Session session;

  @override
  List<Object?> get props => [session];
}

/// 被动失效（互踢/02:00）：驱动路由到失效页，草稿不清。
final class AuthSessionEnded extends AuthState {
  const AuthSessionEnded(this.reason);

  final SessionEndReason reason;

  @override
  List<Object?> get props => [reason];
}

/// 登录动作本身失败（网络/取消等），回到可重试态并带失败信息。
final class AuthSubmitFailure extends AuthState {
  const AuthSubmitFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
