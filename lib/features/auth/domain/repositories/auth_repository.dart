import '../entities/session.dart';

/// 登录/会话。实现：
/// - `FakeAuthRepository`（MOCK，联调前）
/// - `HttpAuthRepository`（POST /auth/login 换 session，接入后端后启用）
abstract interface class AuthRepository {
  /// 读取本地已存 session（secure storage）；无则 null。
  Future<Session?> currentSession();

  /// Entra ID 交互登录 → 后端换 app session（绑 deviceId，踢旧设备）。
  Future<Session> signInWithMicrosoft();

  Future<void> signOut();
}
