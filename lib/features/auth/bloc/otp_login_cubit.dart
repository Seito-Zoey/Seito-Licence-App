import 'package:bloc/bloc.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../../../shared/network/api_exception.dart';
import '../domain/repositories/auth_repository.dart';
import 'otp_login_state.dart';

/// 電郵 OTP 登录编排（mn_staff.email → 发码 → 验码 → session）。
/// 纯两步表单流，无并发写 → Cubit；验码成功后由 view 交给全局 AuthBloc。
class OtpLoginCubit extends Cubit<OtpLoginState> {
  OtpLoginCubit({required AuthRepository authRepository, AppLogger? logger})
    : _repo = authRepository,
      _logger = logger ?? const DevAppLogger(),
      super(const OtpEnteringEmail());

  final AuthRepository _repo;
  final AppLogger _logger;

  /// 发送验证码（进入第二步）。email 格式校验在 view 的 validator 完成。
  Future<void> sendOtp(String staffCode) async {
    if (state is OtpSending || state is OtpVerifying) return;
    emit(OtpSending(staffCode));
    _logger.info('auth.otp_send', {'staffCode': staffCode});
    try {
      final challenge = await _repo.sendOtp(staffCode);
      if (isClosed) return;
      emit(OtpAwaitingCode(challenge));
    } on ApiException catch (e) {
      _fail(e.failure, OtpEnteringEmail(staffCode: staffCode));
    } on AppException catch (e) {
      _fail(e.failure, OtpEnteringEmail(staffCode: staffCode));
    }
  }

  /// 在第二步重发（员工编号不变）。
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

  /// 校验验证码 → session。
  Future<void> verify(String code) async {
    if (state is! OtpAwaitingCode) return;
    final challenge = (state as OtpAwaitingCode).challenge;
    emit(OtpVerifying(challenge));
    _logger.info('auth.otp_verify', {'staffCode': challenge.staffCode});
    try {
      final session = await _repo.verifyOtp(challenge.staffCode, code);
      if (isClosed) return;
      _logger.info('auth.otp_succeeded', {'staffCode': session.staff.code});
      emit(OtpVerified(session));
    } on ApiException catch (e) {
      _fail(e.failure, OtpAwaitingCode(challenge));
    } on AppException catch (e) {
      _fail(e.failure, OtpAwaitingCode(challenge));
    }
  }

  /// 返回第一步改员工编号。
  void editEmail() {
    final staffCode = switch (state) {
      OtpAwaitingCode(:final challenge) => challenge.staffCode,
      OtpSending(:final staffCode) => staffCode,
      _ => '',
    };
    emit(OtpEnteringEmail(staffCode: staffCode));
  }

  void _fail(Failure failure, OtpLoginState restore) {
    if (isClosed) return;
    _logger.warn('auth.otp_failed', {'code': '${failure.code}'});
    emit(OtpLoginFailed(failure));
    emit(restore);
  }
}
