import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../../../shared/network/api_exception.dart';
import '../domain/entities/session.dart';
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
    on<AuthTokenRejected>(_onTokenRejected);
  }

  final AuthRepository _repo;
  final AppLogger _logger;

  /// expiresAt 到点定时器：App 静置跨过服务端过期点（次日 HKT 02:00）时
  /// 主动弹失效页，不等下一次 API 请求的 401102。设备休眠暂停计时、
  /// 唤醒立即补触发（wall-clock）——恰好覆盖「隔天拿起设备看旧数据」。
  Timer? _expiryTimer;

  /// 每次会话建立重排：到期即发 AuthSessionInvalidated(expired)，
  /// 与 401102 走同一失效路径（clearLocalSession → AuthSessionEnded）。
  void _scheduleExpiry(Session session) {
    _expiryTimer?.cancel();
    final delay = session.expiresAt.difference(DateTime.now());
    _expiryTimer = Timer(delay.isNegative ? Duration.zero : delay, () {
      if (!isClosed) {
        add(const AuthSessionInvalidated(SessionEndReason.expired));
      }
    });
  }

  void _cancelExpiry() {
    _expiryTimer?.cancel();
    _expiryTimer = null;
  }

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(const AuthCheckInProgress());
    final session = await _repo.currentSession();
    if (emit.isDone) return;
    if (session == null || session.isExpired) {
      _cancelExpiry();
      emit(const AuthUnauthenticated());
    } else {
      _scheduleExpiry(session);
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
      _scheduleExpiry(session);
      emit(AuthAuthenticated(session));
    } on ApiException catch (e) {
      if (emit.isDone) return;
      _logger.warn('auth.login_failed', {
        'code': '${e.failure.code}',
        'traceId': e.traceId,
      });
      emit(AuthSubmitFailure(e.failure));
      emit(const AuthUnauthenticated());
    } on AppException catch (e) {
      if (emit.isDone) return;
      _logger.warn('auth.login_failed', {'code': '${e.failure.code}'});
      emit(AuthSubmitFailure(e.failure));
      emit(const AuthUnauthenticated());
    } on Object {
      // 兜底（如后端未实现的登录方式抛 UnsupportedError）：不能停在提交中态
      if (emit.isDone) return;
      _logger.warn('auth.login_failed', {'code': 'unexpected'});
      emit(const AuthSubmitFailure(Failure(FailureCode.unknown)));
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
    _scheduleExpiry(event.session);
    emit(AuthAuthenticated(event.session));
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    _logger.info('auth.logout');
    _cancelExpiry();
    await _repo.signOut();
    if (emit.isDone) return;
    emit(const AuthUnauthenticated());
  }

  Future<void> _onInvalidated(
    AuthSessionInvalidated event,
    Emitter<AuthState> emit,
  ) async {
    _logger.info('auth.session_ended', {'reason': '${event.reason}'});
    _cancelExpiry();
    // 互踢/过期不调 logout 接口（服务端会话已死），同步清本地防旧 token 复活
    await _repo.clearLocalSession();
    if (emit.isDone) return;
    emit(AuthSessionEnded(event.reason));
  }

  /// 401100：清本地会话直接回登录页（不发失效页）。
  Future<void> _onTokenRejected(
    AuthTokenRejected event,
    Emitter<AuthState> emit,
  ) async {
    _logger.info('auth.token_rejected');
    _cancelExpiry();
    await _repo.clearLocalSession();
    if (emit.isDone) return;
    emit(const AuthUnauthenticated());
  }

  @override
  Future<void> close() {
    _cancelExpiry();
    return super.close();
  }
}
