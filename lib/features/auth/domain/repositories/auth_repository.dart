import '../entities/otp_challenge.dart';
import '../entities/session.dart';

/// 登录/会话。实现：
/// - `FakeAuthRepository`（MOCK，`--dart-define=MOCK_AUTH=true` 时使用）
/// - `ApiAuthRepository`（POST /auth/otp/send + /auth/otp/verify，app-api-guide-new.md §1.3）
abstract interface class AuthRepository {
  /// 读取本地已存 session（secure storage）；无则 null。
  Future<Session?> currentSession();

  /// Entra ID 交互登录。后端未实现此接口，ApiAuthRepository 抛 [UnsupportedError]。
  Future<Session> signInWithMicrosoft();

  /// OTP 第一步：按 staffId（7 位工号，不足前缀补零）请求验证码，
  /// 服务端向员工绑定邮箱发码（POST /auth/otp/send → emailMasked + expiresAt）。
  /// 工号不存在 → AppException(FailureCode.staffNotFound)；
  /// 员工未绑定邮箱 → AppException(FailureCode.noEmailBound)。
  /// [language] 决定验证码邮件语言：`zh-CN` / `zh-TW` / `en`；
  /// 缺省/无法识别时服务端回退 zh-TW。
  Future<OtpChallenge> sendOtp(String staffCode, {String? language});

  /// OTP 第二步：验码 → app session（POST /auth/otp/verify → token + expiresAt + staff）。
  /// 码错/过期/次数超限 → AppException(FailureCode.otpInvalid / otpExpired / otpAttemptsExceeded)。
  /// 工号已有活跃会话 → AppException(FailureCode.sessionOccupied)（409200，码不核销）；
  /// 用户确认后带 [force]=true 用同一验证码重试即可顶掉旧设备。
  Future<Session> verifyOtp(String staffCode, String code, {bool force = false});

  /// 主动登出：POST /auth/logout 使服务端立即删除 token，再清本地会话
  /// （接口失败不阻断本地清理）。互踢/过期不要走这里，用 [clearLocalSession]。
  Future<void> signOut();

  /// 只清本地会话（secure storage），不调登出接口。
  /// 被顶掉（401101/session.revoked）或自然过期（401102/401100）时服务端
  /// 侧会话已死，再调 logout 只会多换一次 401，直接清本地即可。
  Future<void> clearLocalSession();
}
