import '../../../../shared/logging/app_logger.dart';
import '../../../../shared/network/api_client.dart';
import '../../domain/entities/otp_challenge.dart';
import '../../domain/entities/session.dart';
import '../../domain/entities/staff.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/session_store.dart';

/// 真实实现：POST /auth/otp/send + /auth/otp/verify（app-api-guide-new.md §1.3）。
/// 两个接口都是公开接口（不带 token）；验签成功后 session 落 [SessionStore]，
/// 之后所有请求由 ApiClient 的 tokenProvider 自动带 Bearer。
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(
    this._api,
    this._sessionStore, {
    AppLogger? logger,
  }) : _logger = logger ?? const DevAppLogger();

  /// 重发冷却兜底秒数：服务端在响应里带 cooldownEndsAt，这里仅作
  /// 缺省/解析失败时的回退值。
  static const _resendCooldownSec = 60;

  final ApiClient _api;
  final SessionStore _sessionStore;
  final AppLogger _logger;

  @override
  Future<Session?> currentSession() => _sessionStore.read();

  @override
  Future<Session> signInWithMicrosoft() {
    // 后端无 Entra 接口（guide 未列）；仅 MOCK 环境可用
    throw UnsupportedError('signInWithMicrosoft is not implemented by backend');
  }

  @override
  Future<OtpChallenge> sendOtp(String staffCode, {String? language}) async {
    final staffId = normalizeStaffCode(staffCode);
    final data = await _api.post(
      '/auth/otp/send',
      // language 决定邮件文案语言；缺省服务端回退 zh-TW
      body: {'staffId': staffId, 'language': ?language},
    );
    if (data is! Map<String, dynamic>) {
      _logger.warn('auth.otp_send_bad_payload', {'staffCode': staffId});
      throw const FormatException('otp/send payload is not an object');
    }
    return OtpChallenge(
      staffCode: staffId,
      emailMasked: _str(data['emailMasked']) ?? '',
      expiresAt: _parseDate(data['expiresAt']),
      resendAfterSec: _cooldownSec(data['cooldownEndsAt']),
    );
  }

  @override
  Future<Session> verifyOtp(
    String staffCode,
    String code, {
    bool force = false,
  }) async {
    final staffId = normalizeStaffCode(staffCode);
    final data = await _api.post(
      '/auth/otp/verify',
      body: {'staffId': staffId, 'code': code, if (force) 'force': true},
    );
    if (data is! Map<String, dynamic>) {
      _logger.warn('auth.otp_verify_bad_payload', {'staffCode': staffId});
      throw const FormatException('otp/verify payload is not an object');
    }
    final session = _parseSession(data);
    if (session == null) {
      _logger.warn('auth.otp_verify_bad_payload', {'staffCode': staffId});
      throw const FormatException('otp/verify missing token/expiresAt/staff');
    }
    await _sessionStore.write(session);
    return session;
  }

  @override
  Future<void> signOut() async {
    // POST /auth/logout：服务端立即删除 token。best-effort——token 已失效
    // 或断网时接口会失败，不阻断本地清理（401100 回调走 clearLocalSession，
    // 不会递归回这里）
    try {
      await _api.post('/auth/logout');
    } on Object catch (e) {
      _logger.warn('auth.logout_failed', {'error': '$e'});
    }
    await _sessionStore.clear();
  }

  @override
  Future<void> clearLocalSession() => _sessionStore.clear();

  /// 工号归一化：trim + 前缀补零至 7 位（工号保留前导零，不转数字）。
  static String normalizeStaffCode(String code) => code.trim().padLeft(7, '0');

  /// verify 回执 `{token, expiresAt, staff:{staffId,name,nameEn,position}}` → Session；
  /// 关键字段缺失返回 null（由调用方抛异常），其余字段宽容解析。
  static Session? _parseSession(Map<String, dynamic> data) {
    final token = _str(data['token']);
    final expiresAtRaw = _str(data['expiresAt']);
    final expiresAt = expiresAtRaw == null
        ? null
        : DateTime.tryParse(expiresAtRaw)?.toLocal();
    final staffJson = data['staff'];
    if (token == null ||
        token.isEmpty ||
        expiresAt == null ||
        staffJson is! Map<String, dynamic>) {
      return null;
    }
    // staffId 为空工号会让 /jobs/today?staffId= 过滤异常——按解析失败处理
    final staffId = _str(staffJson['staffId']);
    if (staffId == null || staffId.isEmpty) return null;
    return Session(
      accessToken: token,
      expiresAt: expiresAt,
      staff: Staff(
        code: staffId,
        name1: _str(staffJson['name']) ?? '',
        name2: _str(staffJson['nameEn']) ?? '',
        position: _str(staffJson['position']) ?? '',
      ),
    );
  }

  /// 由服务端 cooldownEndsAt 派生剩余冷却秒数；缺失/无法解析/已过
  /// 都回退到默认值（冷却已过时回 0，让服务端 429200 做最终裁决）。
  static int _cooldownSec(Object? value) {
    if (value is! String) return _resendCooldownSec;
    final endsAt = DateTime.tryParse(value)?.toLocal();
    if (endsAt == null) return _resendCooldownSec;
    return endsAt.difference(DateTime.now()).inSeconds.clamp(
      0,
      _resendCooldownSec,
    );
  }

  static DateTime _parseDate(Object? value) =>
      value is String
          ? (DateTime.tryParse(value)?.toLocal() ??
                DateTime.now().add(const Duration(minutes: 10)))
          : DateTime.now().add(const Duration(minutes: 10));

  static String? _str(Object? value) => value is String ? value : null;
}
