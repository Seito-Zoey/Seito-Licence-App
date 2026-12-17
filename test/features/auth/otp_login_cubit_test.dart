import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/auth/bloc/otp_login_cubit.dart';
import 'package:seito_licence_app/features/auth/bloc/otp_login_state.dart';
import 'package:seito_licence_app/features/auth/domain/entities/otp_challenge.dart';
import 'package:seito_licence_app/features/auth/domain/entities/session.dart';
import 'package:seito_licence_app/features/auth/domain/entities/staff.dart';
import 'package:seito_licence_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:seito_licence_app/shared/error/failure.dart';

class _StubAuthRepository implements AuthRepository {
  /// 非 force 验码一律抛 409200（模拟他机在线）；force 才放行。
  bool conflictUntilForce = false;

  Object? verifyError;
  bool? lastForce;

  static final challenge = OtpChallenge(
    staffCode: '1000001',
    emailMasked: 'm***@seitopos.com',
    expiresAt: DateTime(2026, 12, 17, 10),
    resendAfterSec: 60,
  );

  static Session session() => Session(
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
  Future<Session?> currentSession() async => null;

  @override
  Future<Session> signInWithMicrosoft() => throw UnimplementedError();

  @override
  Future<OtpChallenge> sendOtp(String staffCode) async => challenge;

  @override
  Future<Session> verifyOtp(
    String staffCode,
    String code, {
    bool force = false,
  }) async {
    lastForce = force;
    final error = verifyError;
    if (error != null) throw error;
    if (conflictUntilForce && !force) {
      throw const AppException(
        Failure(FailureCode.sessionOccupied, rawCode: 409200),
      );
    }
    return session();
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<void> clearLocalSession() async {}
}

void main() {
  group('OtpLoginCubit.verify — 单设备互踢确认（app-api-guide §1.3）', () {
    late _StubAuthRepository repo;

    blocTest<OtpLoginCubit, OtpLoginState>(
      '409200 → 发 OtpSessionConflict 瞬时态后回到等待输入（码不核销）',
      build: () {
        repo = _StubAuthRepository()..conflictUntilForce = true;
        return OtpLoginCubit(authRepository: repo);
      },
      seed: () => OtpAwaitingCode(_StubAuthRepository.challenge),
      act: (cubit) => cubit.verify('246810'),
      expect: () => [
        isA<OtpVerifying>(),
        isA<OtpSessionConflict>()
            .having((s) => s.code, 'code', '246810')
            .having(
              (s) => s.challenge.staffCode,
              'challenge.staffCode',
              '1000001',
            ),
        isA<OtpAwaitingCode>(),
      ],
    );

    blocTest<OtpLoginCubit, OtpLoginState>(
      '确认后 verify(force: true) → 携带 force 重试并签发 session',
      build: () {
        repo = _StubAuthRepository()..conflictUntilForce = true;
        return OtpLoginCubit(authRepository: repo);
      },
      seed: () => OtpAwaitingCode(_StubAuthRepository.challenge),
      act: (cubit) async {
        await cubit.verify('246810');
        await cubit.verify('246810', force: true);
      },
      verify: (_) => expect(repo.lastForce, isTrue),
      expect: () => [
        isA<OtpVerifying>(),
        isA<OtpSessionConflict>(),
        isA<OtpAwaitingCode>(),
        isA<OtpVerifying>(),
        isA<OtpVerified>(),
      ],
    );

    blocTest<OtpLoginCubit, OtpLoginState>(
      '普通验码错误 → OtpLoginFailed 后回到等待输入，不发冲突态',
      build: () {
        repo = _StubAuthRepository()
          ..verifyError = const AppException(
            Failure(FailureCode.otpInvalid, rawCode: 401103),
          );
        return OtpLoginCubit(authRepository: repo);
      },
      seed: () => OtpAwaitingCode(_StubAuthRepository.challenge),
      act: (cubit) => cubit.verify('000000'),
      expect: () => [
        isA<OtpVerifying>(),
        isA<OtpLoginFailed>(),
        isA<OtpAwaitingCode>(),
      ],
    );
  });
}
