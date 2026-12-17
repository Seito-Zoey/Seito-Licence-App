import '../entities/session.dart';

/// 本地会话存储：token 必须落平台安全存储（Keychain / EncryptedSharedPreferences），
/// 不放普通 SharedPreferences 或日志（app-api-guide-new.md §1.3）。
/// 实现：`SecureSessionStore`（data/stores）。
abstract interface class SessionStore {
  /// 读取已存 session；无或解析失败 → null。
  Future<Session?> read();

  Future<void> write(Session session);

  /// 登出 / token 被服务端拒绝（401100）时调用。
  Future<void> clear();
}
