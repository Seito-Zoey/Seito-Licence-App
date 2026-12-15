// MOCK DATA — 演示用假实现，接入真实接口时替换为 HttpAuthRepository。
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

  @override
  Future<Session?> currentSession() async {
    await Future<void>.delayed(latency);
    return _session;
  }

  @override
  Future<Session> signInWithMicrosoft() async {
    await Future<void>.delayed(latency);
    final now = DateTime.now();
    final session = Session(
      accessToken: 'mock-access-token',
      refreshToken: 'mock-refresh-token',
      expiresAt: DateTime(now.year, now.month, now.day + 1, 2),
      staff: const Staff(
        staffId: 'S001',
        name: '陳大文',
        nameEn: 'Frankie Chan',
        position: '現場支援工程師',
        initials: 'FC',
      ),
    );
    _session = session;
    return session;
  }

  @override
  Future<void> signOut() async {
    _session = null;
  }
}
