import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../shared/logging/app_logger.dart';
import '../../../shared/network/api_exception.dart';
import '../domain/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// 登录/会话编排。写服务端 + 需审计 → 用 Bloc（登录按钮 droppable 防连点）。
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthRepository authRepository, AppLogger? logger})
    : _repo = authRepository,
      _logger = logger ?? const DevAppLogger(),
      super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginSubmitted>(_onLoginSubmitted, transformer: droppable());
    on<AuthSessionEstablished>(_onSessionEstablished);
    on<AuthLogoutRequested>(_onLogout, transformer: droppable());
    on<AuthSessionInvalidated>(_onInvalidated);
  }

  final AuthRepository _repo;
  final AppLogger _logger;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(const AuthCheckInProgress());
    final session = await _repo.currentSession();
    if (emit.isDone) return;
    if (session == null || session.isExpired) {
      emit(const AuthUnauthenticated());
    } else {
      emit(AuthAuthenticated(session));
    }
  }

  Future<void> _onLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthSubmitInProgress());
    _logger.info('auth.login_started');
    try {
      final session = await _repo.signInWithMicrosoft();
      if (emit.isDone) return;
      _logger.info('auth.login_succeeded', {'staffCode': session.staff.code});
      emit(AuthAuthenticated(session));
    } on ApiException catch (e) {
      if (emit.isDone) return;
      _logger.warn('auth.login_failed', {
        'code': '${e.failure.code}',
        'traceId': e.traceId,
      });
      emit(AuthSubmitFailure(e.failure));
      emit(const AuthUnauthenticated());
    }
  }

  void _onSessionEstablished(
    AuthSessionEstablished event,
    Emitter<AuthState> emit,
  ) {
    _logger.info('auth.session_established', {
      'staffCode': event.session.staff.code,
    });
    emit(AuthAuthenticated(event.session));
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    _logger.info('auth.logout');
    await _repo.signOut();
    if (emit.isDone) return;
    emit(const AuthUnauthenticated());
  }

  void _onInvalidated(AuthSessionInvalidated event, Emitter<AuthState> emit) {
    _logger.info('auth.session_ended', {'reason': '${event.reason}'});
    emit(AuthSessionEnded(event.reason));
  }
}
