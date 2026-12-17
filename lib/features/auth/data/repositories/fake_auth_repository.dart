// MOCK DATA — 演示用假实现，接入真实接口时替换为 ApiAuthRepository。
import 'dart:async';

import '../../../../shared/error/failure.dart';
import '../../domain/entities/otp_challenge.dart';
import '../../domain/entities/session.dart';
import '../../domain/entities/staff.dart';
import '../../domain/repositories/auth_repository.dart';

/// MOCK：跳过 Entra，直接返回固定员工的假 session。
/// expiresAt 设为 24h 后（真实值由服务端下发）。
@Deprecated('MOCK 实现：--dart-define=MOCK_AUTH=true 时使用；默认走 ApiAuthRepository')
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.latency = const Duration(milliseconds: 800)});

  final Duration latency;
  Session? _session;

  /// MOCK 员工表（key=工号，7 位补零）。
  static const _staffByCode = {
    '1000001': Staff(
      code: '1000001',
      name1: '陳大文',
      name2: 'Frankie Chan',
      position: '現場維修技師',
    ),
    '1000002': Staff(
      code: '1000002',
      name1: '李志明',
      name2: 'Demo Lee',
      position: '維修技師',
    ),
    '0000001': Staff(
      code: '0000001',
      name1: '測試員',
      name2: 'Test User',
      position: '測試',
    ),
  };

  /// 工号归一化：trim + 前缀补零至 7 位。
  static String normalizeStaffCode(String code) => code.trim().padLeft(7, '0');

  static const _devCode = '246810';
  String? _pendingOtpCode;

  @override
  Future<Session?> currentSession() async {
    await Future<void>.delayed(latency);
    return _session;
  }

  @override
  Future<Session> signInWithMicrosoft() async {
    await Future<void>.delayed(latency);
    return _newSession(_staffByCode['0000001']!);
  }

  @override
  Future<OtpChallenge> sendOtp(String staffCode) async {
    await Future<void>.delayed(latency);
    final normalized = normalizeStaffCode(staffCode);
    final entry = _staffByCode[normalized];
    if (entry == null) {
      throw const AppException(Failure(FailureCode.staffNotFound));
    }
    _pendingOtpCode = normalized;
    return OtpChallenge(
      staffCode: normalized,
      emailMasked: 'm***@seitopos.com',
      expiresAt: DateTime.now().add(const Duration(minutes: 10)),
      resendAfterSec: 60,
      devCode: _devCode,
    );
  }

  @override
  Future<Session> verifyOtp(
    String staffCode,
    String code, {
    bool force = false,
  }) async {
    await Future<void>.delayed(latency);
    final normalized = normalizeStaffCode(staffCode);
    if (normalized != _pendingOtpCode || code != _devCode) {
      throw const AppException(Failure(FailureCode.otpInvalid));
    }
    // MOCK 单设备互踢演练：工号 1000002 视作已在别机登入，
    // 不带 force 抛 409200 等价错误，确认后 force=true 放行。
    if (normalized == '1000002' && !force) {
      throw const AppException(
        Failure(FailureCode.sessionOccupied, rawCode: 409200),
      );
    }
    return _newSession(_staffByCode[normalized]!);
  }

  Session _newSession(Staff staff) {
    final session = Session(
      accessToken: 'mock-access-token',
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      staff: staff,
    );
    _session = session;
    return session;
  }

  @override
  Future<void> signOut() => clearLocalSession();

  @override
  Future<void> clearLocalSession() async {
    _session = null;
    _pendingOtpCode = null;
  }
}
