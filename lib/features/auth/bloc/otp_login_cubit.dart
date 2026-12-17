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

  /// 发送验证码（进入第二步）。工号格式校验在 view 的 validator 完成。
  Future<void> sendOtp(String staffCode) async {
    if (state is OtpSending || state is OtpVerifying) return;
    emit(OtpSending(staffCode));
    _logger.info('auth.otp_send', {'staffCode': staffCode});
    try {
      final challenge = await _repo.sendOtp(staffCode);
      if (isClosed) return;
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
    emit(OtpSending(current.staffCode));
    try {
      final challenge = await _repo.sendOtp(current.staffCode);
      if (isClosed) return;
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
  void _onVerifyFailure(Failure failure, OtpChallenge challenge, String code) {
    if (failure.code == FailureCode.sessionOccupied) {
      if (isClosed) return;
      _logger.info('auth.otp_conflict', {'staffCode': challenge.staffCode});
      emit(OtpSessionConflict(challenge, code));
      emit(OtpAwaitingCode(challenge));
      return;
    }
    _fail(failure, OtpAwaitingCode(challenge));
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
