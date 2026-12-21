import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/l10n/language_file_codec.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/logging/app_logger.dart';
import '../../../shared/widgets/confirm_dialog_actions.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/otp_login_cubit.dart';
import '../bloc/otp_login_state.dart';
import '../domain/repositories/auth_repository.dart';
import 'otp_login_view.dart';

/// OTP 登录页（工号 → 邮箱验证码）。OtpLoginCubit 页面级持有；
/// 验码成功把 session 交给全局 AuthBloc，跳转由 router redirect 负责。
class OtpLoginPage extends StatefulWidget {
  const OtpLoginPage({super.key});

  @override
  State<OtpLoginPage> createState() => _OtpLoginPageState();
}

class _OtpLoginPageState extends State<OtpLoginPage> {
  /// 最近一次提交失败的提示：内联显示在登录按钮下方（非屏幕底部 SnackBar）；
  /// 下一次发起发码/验码时清除。
  String? _errorText;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => OtpLoginCubit(
        authRepository: context.read<AuthRepository>(),
        logger: context.read<AppLogger>(),
      ),
      child: BlocConsumer<OtpLoginCubit, OtpLoginState>(
        listenWhen: (_, current) =>
            current is OtpLoginFailed ||
            current is OtpVerified ||
            current is OtpSessionConflict ||
            current is OtpSending ||
            current is OtpVerifying,
        listener: (context, state) {
          switch (state) {
            case OtpLoginFailed(:final failure):
              setState(
                () => _errorText = context.messageForFailure(failure),
              );
            case OtpVerified(:final session):
              context.read<AuthBloc>().add(AuthSessionEstablished(session));
            case OtpSessionConflict(:final challenge, :final code):
              _confirmForceLogin(context, challenge.staffCode, code);
            case OtpSending() || OtpVerifying():
              setState(() => _errorText = null);
            case _:
              break;
          }
        },
        builder: (context, state) => OtpLoginView(
          state: state,
          errorText: _errorText,
          // language = App 当前生效语言（Localizations 已含跟随系统回退），
          // 服务端据此选验证码邮件文案
          onSendOtp: (staffCode) => context.read<OtpLoginCubit>().sendOtp(
            staffCode,
            language: LanguageFileCodec.apiValueForLocale(
              Localizations.localeOf(context),
            ),
          ),
          onVerify: (code) => context.read<OtpLoginCubit>().verify(code),
          onResend: () => context.read<OtpLoginCubit>().resend(),
          onEditStaffCode: () =>
              context.read<OtpLoginCubit>().editStaffCode(),
          onUseMicrosoft: () => context.go('/login'),
        ),
      ),
    );
  }

  /// 409200 二次确认（app-api-guide §1.3）：同一验证码不核销，确认后 force 重试。
  Future<void> _confirmForceLogin(
    BuildContext context,
    String staffCode,
    String code,
  ) async {
    final cubit = context.read<OtpLoginCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.otpConflictTitle),
        content: Text(dialogContext.l10n.otpConflictBody(staffCode)),
        actionsPadding: EdgeInsets.zero,
        actions: [
          ConfirmDialogActions(
            confirmLabel: dialogContext.l10n.otpForceLogin,
          ),
        ],
      ),
    );
    if ((confirmed ?? false) && context.mounted) {
      cubit.verify(code, force: true);
    }
  }
}
