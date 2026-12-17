// MOCK DATA — 演示用假实现，接入真实接口时替换为 HttpAuthRepository。
import 'dart:async';

import '../../../../shared/domain/bilingual_desc.dart';
import '../../../../shared/error/failure.dart';
import '../../domain/entities/otp_challenge.dart';
import '../../domain/entities/session.dart';
import '../../domain/entities/staff.dart';
import '../../domain/repositories/auth_repository.dart';

/// MOCK：跳过 Entra，直接返回固定员工的假 session。
/// expiresAt 设到次日 02:00（本地时区近似，真实值由服务端下发）。
@Deprecated('MOCK 实现：接入真实后端后删除（USE_FAKE_DATA=false 时改用 Api 实现）')
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.latency = const Duration(milliseconds: 800)});

  final Duration latency;
  Session? _session;

  /// MOCK mn_staff 行（key=code char(7)，email 内嵌于 Staff）。
  /// code 不足 7 位时前缀补零后查表。
  static const _staffByCode = {
    '1000001': Staff(
      code: '1000001',
      name1: '陳大文',
      name2: 'Frankie Chan',
      dept: 'SRV',
      post: 'T01',
      email: 'frankie.chan@seito.com.hk',
      deptDesc: BilingualDesc(desc1: 'Service Dept', desc2: '維修部'),
      postDesc: BilingualDesc(desc1: 'Field Technician', desc2: '現場維修技師'),
    ),
    '1000002': Staff(
      code: '1000002',
      name1: '李志明',
      name2: 'Demo Lee',
      dept: 'SRV',
      post: 'T02',
      email: 'demo@seito.com.hk',
      deptDesc: BilingualDesc(desc1: 'Service Dept', desc2: '維修部'),
      postDesc: BilingualDesc(desc1: 'Technician', desc2: '維修技師'),
    ),
  };

  /// mn_staff.code 归一化：trim + 前缀补零至 char(7)。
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
      throw const AppException(Failure(FailureCode.notFound));
    }
    _pendingOtpCode = normalized;
    return OtpChallenge(
      staffCode: normalized,
      email: entry.email,
      ttlSec: 300,
      resendAfterSec: 60,
      devCode: _devCode,
    );
  }

  @override
  Future<Session> verifyOtp(String staffCode, String code) async {
    await Future<void>.delayed(latency);
    final normalized = normalizeStaffCode(staffCode);
    if (normalized != _pendingOtpCode || code != _devCode) {
      throw const AppException(Failure(FailureCode.unauthorized));
    }
    return _newSession(_staffByCode[normalized]!);
  }

  Session _newSession(Staff staff) {
    final now = DateTime.now();
    final session = Session(
      accessToken: 'mock-access-token',
      refreshToken: 'mock-refresh-token',
      expiresAt: DateTime(now.year, now.month, now.day + 1, 2),
      staff: staff,
    );
    _session = session;
    return session;
  }

  @override
  Future<void> signOut() async {
    _session = null;
    _pendingOtpCode = null;
  }
}
