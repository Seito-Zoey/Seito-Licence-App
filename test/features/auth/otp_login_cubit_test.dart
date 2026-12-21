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
  int sendCount = 0;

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
  Future<OtpChallenge> sendOtp(String staffCode, {String? language}) async {
    sendCount++;
    return challenge;
  }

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

  group('OtpLoginCubit 安全闭环', () {
    late _StubAuthRepository repo;

    blocTest<OtpLoginCubit, OtpLoginState>(
      'otpAttemptsExceeded（401105）→ 回第一步重新发码（码已核销）',
      build: () {
        repo = _StubAuthRepository()
          ..verifyError = const AppException(
            Failure(FailureCode.otpAttemptsExceeded, rawCode: 401105),
          );
        return OtpLoginCubit(authRepository: repo);
      },
      seed: () => OtpAwaitingCode(_StubAuthRepository.challenge),
      act: (cubit) => cubit.verify('000000'),
      expect: () => [
        isA<OtpVerifying>(),
        isA<OtpLoginFailed>(),
        isA<OtpEnteringStaffCode>().having(
          (s) => s.staffCode,
          'staffCode',
          '1000001',
        ),
      ],
    );

    blocTest<OtpLoginCubit, OtpLoginState>(
      '本地累计 5 次 otpInvalid → 回第一步（服务端未报 401105 也兜底）',
      build: () {
        repo = _StubAuthRepository()
          ..verifyError = const AppException(
            Failure(FailureCode.otpInvalid, rawCode: 401103),
          );
        return OtpLoginCubit(authRepository: repo);
      },
      seed: () => OtpAwaitingCode(_StubAuthRepository.challenge),
      act: (cubit) async {
        for (var i = 0; i < 5; i++) {
          await cubit.verify('000000');
        }
      },
      verify: (cubit) =>
          expect(cubit.state, isA<OtpEnteringStaffCode>()),
    );

    blocTest<OtpLoginCubit, OtpLoginState>(
      'otpExpired → 留在等待输入态走 resend 补码（不踢回第一步）',
      build: () {
        repo = _StubAuthRepository()
          ..verifyError = const AppException(
            Failure(FailureCode.otpExpired, rawCode: 401104),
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

    blocTest<OtpLoginCubit, OtpLoginState>(
      '发码间隔 <30s → rateLimited，不打服务端（防邮箱轰炸/工号枚举）',
      build: () {
        repo = _StubAuthRepository();
        return OtpLoginCubit(authRepository: repo);
      },
      act: (cubit) async {
        await cubit.sendOtp('1000001');
        await cubit.sendOtp('1000002');
      },
      verify: (_) => expect(repo.sendCount, 1),
      expect: () => [
        isA<OtpSending>(),
        isA<OtpAwaitingCode>(),
        isA<OtpLoginFailed>().having(
          (s) => s.failure.code,
          'failure.code',
          FailureCode.rateLimited,
        ),
        isA<OtpEnteringStaffCode>().having(
          (s) => s.staffCode,
          'staffCode',
          '1000002',
        ),
      ],
    );

    blocTest<OtpLoginCubit, OtpLoginState>(
      '冷却期内 resend → rateLimited 留在等待输入态，不打服务端',
      build: () {
        repo = _StubAuthRepository();
        return OtpLoginCubit(authRepository: repo);
      },
      act: (cubit) async {
        await cubit.sendOtp('1000001');
        await cubit.resend();
      },
      verify: (_) => expect(repo.sendCount, 1),
      expect: () => [
        isA<OtpSending>(),
        isA<OtpAwaitingCode>(),
        isA<OtpLoginFailed>().having(
          (s) => s.failure.code,
          'failure.code',
          FailureCode.rateLimited,
        ),
        isA<OtpAwaitingCode>(),
      ],
    );

    blocTest<OtpLoginCubit, OtpLoginState>(
      '验码失败后 resend 立即放行（旧码已失效，不受发码冷却限制）',
      build: () {
        repo = _StubAuthRepository();
        return OtpLoginCubit(authRepository: repo);
      },
      act: (cubit) async {
        await cubit.sendOtp('1000001');
        repo.verifyError = const AppException(
          Failure(FailureCode.otpInvalid, rawCode: 401103),
        );
        await cubit.verify('000000');
        repo.verifyError = null;
        await cubit.resend();
      },
      verify: (_) => expect(repo.sendCount, 2),
      expect: () => [
        isA<OtpSending>(),
        isA<OtpAwaitingCode>(),
        isA<OtpVerifying>(),
        isA<OtpLoginFailed>(),
        isA<OtpAwaitingCode>(),
        isA<OtpSending>(),
        isA<OtpAwaitingCode>(),
      ],
    );
  });
}
