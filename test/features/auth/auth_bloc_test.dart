import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/auth/bloc/auth_bloc.dart';
import 'package:seito_licence_app/features/auth/bloc/auth_event.dart';
import 'package:seito_licence_app/features/auth/bloc/auth_state.dart';
import 'package:seito_licence_app/features/auth/domain/entities/otp_challenge.dart';
import 'package:seito_licence_app/features/auth/domain/entities/session.dart';
import 'package:seito_licence_app/features/auth/domain/entities/staff.dart';
import 'package:seito_licence_app/features/auth/domain/repositories/auth_repository.dart';

class _FakeAuthRepository implements AuthRepository {
  Session? session;
  int signOutCount = 0;
  int localClearCount = 0;

  static Session liveSession() => Session(
    accessToken: 'tok',
    expiresAt: DateTime.now().add(const Duration(hours: 24)),
    staff: const Staff(
      code: '1000001',
      name1: '陳大文',
      name2: 'Frankie Chan',
      position: 'Field Technician',
    ),
  );

  @override
  Future<Session?> currentSession() async => session;

  @override
  Future<Session> signInWithMicrosoft() async => session = liveSession();

  @override
  Future<OtpChallenge> sendOtp(String staffCode, {String? language}) =>
      throw UnimplementedError();

  @override
  Future<Session> verifyOtp(
    String staffCode,
    String code, {
    bool force = false,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {
    signOutCount++;
    session = null;
  }

  @override
  Future<void> clearLocalSession() async {
    localClearCount++;
    session = null;
  }
}

void main() {
  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'AuthStarted：无存档会话 → AuthUnauthenticated',
      build: () => AuthBloc(authRepository: _FakeAuthRepository()),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [isA<AuthCheckInProgress>(), isA<AuthUnauthenticated>()],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthStarted：有有效会话 → AuthAuthenticated',
      build: () => AuthBloc(
        authRepository: _FakeAuthRepository()
          ..session = _FakeAuthRepository.liveSession(),
      ),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [isA<AuthCheckInProgress>(), isA<AuthAuthenticated>()],
    );

    late _FakeAuthRepository repo;

    blocTest<AuthBloc, AuthState>(
      'AuthTokenRejected：清本地会话并回未登录（401100 不发失效页）',
      build: () {
        repo = _FakeAuthRepository()
          ..session = _FakeAuthRepository.liveSession();
        return AuthBloc(authRepository: repo);
      },
      seed: () => AuthAuthenticated(_FakeAuthRepository.liveSession()),
      act: (bloc) => bloc.add(const AuthTokenRejected()),
      verify: (_) {
        // 401100 只清本地，不调 logout 接口（token 服务端已拒）
        expect(repo.localClearCount, 1);
        expect(repo.signOutCount, 0);
      },
      expect: () => [isA<AuthUnauthenticated>()],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthLogoutRequested：调 logout 接口（服务端删 token）再回未登录',
      build: () {
        repo = _FakeAuthRepository()
          ..session = _FakeAuthRepository.liveSession();
        return AuthBloc(authRepository: repo);
      },
      seed: () => AuthAuthenticated(_FakeAuthRepository.liveSession()),
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      verify: (_) {
        expect(repo.signOutCount, 1);
        expect(repo.localClearCount, 0);
      },
      expect: () => [isA<AuthUnauthenticated>()],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthSessionInvalidated：清本地会话并发 AuthSessionEnded',
      build: () {
        repo = _FakeAuthRepository()
          ..session = _FakeAuthRepository.liveSession();
        return AuthBloc(authRepository: repo);
      },
      seed: () => AuthAuthenticated(_FakeAuthRepository.liveSession()),
      act: (bloc) =>
          bloc.add(const AuthSessionInvalidated(SessionEndReason.kicked)),
      verify: (_) {
        // 互踢只清本地，不调 logout 接口（服务端会话已删）
        expect(repo.localClearCount, 1);
        expect(repo.signOutCount, 0);
      },
      expect: () => [
        isA<AuthSessionEnded>().having(
          (s) => s.reason,
          'reason',
          SessionEndReason.kicked,
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'expiresAt 到点：定时器主动失效 → AuthSessionEnded(expired)',
      build: () {
        repo = _FakeAuthRepository()
          ..session = Session(
            accessToken: 'tok',
            expiresAt: DateTime.now().add(const Duration(milliseconds: 150)),
            staff: const Staff(
              code: '1000001',
              name1: '陳大文',
              name2: 'Frankie Chan',
              position: 'Field Technician',
            ),
          );
        return AuthBloc(authRepository: repo);
      },
      act: (bloc) => bloc.add(const AuthStarted()),
      wait: const Duration(milliseconds: 500),
      verify: (_) {
        // 定时器走与 401102 同一路径：清本地会话，不调 logout
        expect(repo.localClearCount, 1);
        expect(repo.signOutCount, 0);
      },
      expect: () => [
        isA<AuthCheckInProgress>(),
        isA<AuthAuthenticated>(),
        isA<AuthSessionEnded>().having(
          (s) => s.reason,
          'reason',
          SessionEndReason.expired,
        ),
      ],
    );
  });
}
