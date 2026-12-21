import 'package:bloc/bloc.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../../../shared/network/api_exception.dart';
import '../domain/entities/otp_challenge.dart';
import '../domain/repositories/auth_repository.dart';
import 'otp_login_state.dart';

/// OTP 登录编排（staffId → 发码到绑定邮箱 → 验码 → session）。
/// 纯两步表单流，无并发写 → Cubit；验码成功后由 view 交给全局 AuthBloc。
class OtpLoginCubit extends Cubit<OtpLoginState> {
  OtpLoginCubit({required AuthRepository authRepository, AppLogger? logger})
    : _repo = authRepository,
      _logger = logger ?? const DevAppLogger(),
      super(const OtpEnteringStaffCode());

  final AuthRepository _repo;
  final AppLogger _logger;

  /// 两次成功发码的最小间隔：防邮箱轰炸/工号枚举（服务端另有 throttler，
  /// 这里是客户端一层；30s < resend 冷却 60s，正常路径无感）。
  static const _minSendInterval = Duration(seconds: 30);

  /// 同一 challenge 本地验码失败上限：到顶回第一步重新发码。
  /// 服务端 401105 是权威上限，此计数兜底（防客户端无限重试）。
  /// ⚠️ 与服务端约定一致：服务端调整 401105 上限时此处同步改。
  static const _maxVerifyAttempts = 5;

  /// 最近一次发码用的邮件语言：resend 无显式入参，沿用首次值。
  String? _language;

  /// 最近一次成功发码时刻（客户端节流基准）。
  DateTime? _lastSendAt;

  /// 当前 challenge 的连续验码失败计数（换码/新发码归零）。
  int _verifyFailures = 0;

  bool get _inSendCooldown {
    final last = _lastSendAt;
    return last != null && DateTime.now().difference(last) < _minSendInterval;
  }

  /// 发送验证码（进入第二步）。工号格式校验在 view 的 validator 完成。
  /// [language] = App 当前生效语言（zh-CN/zh-TW/en），服务端按它选邮件文案。
  Future<void> sendOtp(String staffCode, {String? language}) async {
    if (state is OtpSending || state is OtpVerifying) return;
    if (_inSendCooldown) {
      _fail(
        const Failure(FailureCode.rateLimited),
        OtpEnteringStaffCode(staffCode: staffCode),
      );
      return;
    }
    _language = language;
    emit(OtpSending(staffCode));
    _logger.info('auth.otp_send', {'staffCode': staffCode});
    try {
      final challenge = await _repo.sendOtp(staffCode, language: language);
      if (isClosed) return;
      _lastSendAt = DateTime.now();
      _verifyFailures = 0;
      emit(OtpAwaitingCode(challenge));
    } on ApiException catch (e) {
      _fail(e.failure, OtpEnteringStaffCode(staffCode: staffCode));
    } on AppException catch (e) {
      _fail(e.failure, OtpEnteringStaffCode(staffCode: staffCode));
    }
  }

  /// 在第二步重发（工号不变）。
  Future<void> resend() async {
    if (state is! OtpAwaitingCode) return;
    final current = (state as OtpAwaitingCode).challenge;
    if (_inSendCooldown) {
      _fail(const Failure(FailureCode.rateLimited), OtpAwaitingCode(current));
      return;
    }
    emit(OtpSending(current.staffCode));
    try {
      final challenge = await _repo.sendOtp(
        current.staffCode,
        language: _language,
      );
      if (isClosed) return;
      _lastSendAt = DateTime.now();
      _verifyFailures = 0;
      emit(OtpAwaitingCode(challenge));
    } on ApiException catch (e) {
      _fail(e.failure, OtpAwaitingCode(current));
    } on AppException catch (e) {
      _fail(e.failure, OtpAwaitingCode(current));
    }
  }

  /// 校验验证码 → session。[force] 为单设备互踢的二次确认重试。
  Future<void> verify(String code, {bool force = false}) async {
    if (state is! OtpAwaitingCode) return;
    final challenge = (state as OtpAwaitingCode).challenge;
    emit(OtpVerifying(challenge));
    _logger.info('auth.otp_verify', {
      'staffCode': challenge.staffCode,
      'force': force,
    });
    try {
      final session = await _repo.verifyOtp(
        challenge.staffCode,
        code,
        force: force,
      );
      if (isClosed) return;
      _logger.info('auth.otp_succeeded', {'staffCode': session.staff.code});
      emit(OtpVerified(session));
    } on ApiException catch (e) {
      _onVerifyFailure(e.failure, challenge, code);
    } on AppException catch (e) {
      _onVerifyFailure(e.failure, challenge, code);
    }
  }

  /// 409200 是确认流程而非错误：发 OtpSessionConflict 瞬时态让 page 弹框，
  /// 随后恢复输入态等待用户取消或 force 重试（验证码未被核销）。
  /// 码错累计到限（服务端 401105 或本地 5 次兜底）回第一步重新发码——
  /// 旧码已死，留在输入态是死胡同；otpExpired 留在等待态走 resend 补码。
  void _onVerifyFailure(Failure failure, OtpChallenge challenge, String code) {
    if (failure.code == FailureCode.sessionOccupied) {
      if (isClosed) return;
      _logger.info('auth.otp_conflict', {'staffCode': challenge.staffCode});
      emit(OtpSessionConflict(challenge, code));
      emit(OtpAwaitingCode(challenge));
      return;
    }
    if (failure.code == FailureCode.otpInvalid) _verifyFailures++;
    // 验码失败 = 当前码已失效/被怀疑：解锁发码节流，让用户立即取新码
    // （服务端节流仍在，每个新码仍需一次完整失败往返才能触发）
    _lastSendAt = null;
    final exhausted = failure.code == FailureCode.otpAttemptsExceeded ||
        _verifyFailures >= _maxVerifyAttempts;
    // 本地兜底到顶时把提示也说成"次数超限"——否则用户只看到"验证码错误"
    // 却被踢回第一步，不知道需要重新获取
    _fail(
      exhausted && failure.code == FailureCode.otpInvalid
          ? const Failure(FailureCode.otpAttemptsExceeded)
          : failure,
      exhausted
          ? OtpEnteringStaffCode(staffCode: challenge.staffCode)
          : OtpAwaitingCode(challenge),
    );
  }

  /// 返回第一步改工号。
  void editStaffCode() {
    final staffCode = switch (state) {
      OtpAwaitingCode(:final challenge) => challenge.staffCode,
      OtpSending(:final staffCode) => staffCode,
      _ => '',
    };
    emit(OtpEnteringStaffCode(staffCode: staffCode));
  }

  void _fail(Failure failure, OtpLoginState restore) {
    if (isClosed) return;
    _logger.warn('auth.otp_failed', {'code': '${failure.code}'});
    emit(OtpLoginFailed(failure));
    emit(restore);
  }
}
