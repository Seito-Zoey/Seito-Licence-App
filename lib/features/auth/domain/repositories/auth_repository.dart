import '../entities/otp_challenge.dart';
import '../entities/session.dart';

/// 登录/会话。实现：
/// - `FakeAuthRepository`（MOCK，联调前）
/// - `HttpAuthRepository`（POST /auth/login 换 session，接入后端后启用）
abstract interface class AuthRepository {
  /// 读取本地已存 session（secure storage）；无则 null。
  Future<Session?> currentSession();

  /// Entra ID 交互登录 → 后端换 app session（绑 deviceId，踢旧设备）。
  Future<Session> signInWithMicrosoft();

  /// 電郵 OTP 第一步：按 mn_staff.code（char(7)，不足前缀补零）查员工，
  /// 向该员工 mn_staff.email 发码（POST /auth/otp/send）。
  /// 员工不存在 → AppException(FailureCode.notFound)。
  Future<OtpChallenge> sendOtp(String staffCode);

  /// 電郵 OTP 第二步：验码 → app session（POST /auth/otp/verify，同 login 互踢语义）。
  /// 码错/过期 → AppException(FailureCode.unauthorized)。
  Future<Session> verifyOtp(String staffCode, String code);

  Future<void> signOut();
}
