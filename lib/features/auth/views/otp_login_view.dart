import 'package:flutter/material.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/header_actions.dart';
import '../bloc/otp_login_state.dart';
import 'otp_login_form.dart';

/// 電郵 OTP 登录纯展示：PRD 主背景 + 白卡，两步（员工编号 → 验证码）。
/// 表单主体为共享的 [OtpLoginForm]（登录页分段选择器内嵌同一实现）。
class OtpLoginView extends StatelessWidget {
  const OtpLoginView({
    super.key,
    required this.state,
    required this.onSendOtp,
    required this.onVerify,
    required this.onResend,
    required this.onEditEmail,
    required this.onUseMicrosoft,
  });

  final OtpLoginState state;
  final ValueChanged<String> onSendOtp;
  final ValueChanged<String> onVerify;
  final VoidCallback onResend;
  final VoidCallback onEditEmail;
  final VoidCallback onUseMicrosoft;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final busy = state is OtpSending || state is OtpVerifying;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned(top: 0, right: Insets.sm, child: HeaderActions()),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Card(
                  margin: const EdgeInsets.all(Insets.xl),
                  child: Padding(
                    padding: const EdgeInsets.all(Insets.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.l10n.appName,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: Insets.sm),
                        Text(
                          context.l10n.otpLoginTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: Insets.xl),
                        OtpLoginForm(
                          state: state,
                          onSendOtp: onSendOtp,
                          onVerify: onVerify,
                          onResend: onResend,
                          onEditEmail: onEditEmail,
                        ),
                        const SizedBox(height: Insets.md),
                        TextButton(
                          onPressed: busy ? null : onUseMicrosoft,
                          child: Text(context.l10n.loginUseMicrosoft),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
