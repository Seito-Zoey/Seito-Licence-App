import 'package:flutter/material.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/header_actions.dart';
import '../bloc/otp_login_state.dart';
import 'otp_login_form.dart';

/// OTP 登录纯展示：PRD 主背景 + 白卡，两步（工号 → 验证码）。
/// 表单主体为共享的 [OtpLoginForm]（登录页分段选择器内嵌同一实现）。
class OtpLoginView extends StatelessWidget {
  const OtpLoginView({
    super.key,
    required this.state,
    required this.onSendOtp,
    required this.onVerify,
    required this.onResend,
    required this.onEditStaffCode,
    required this.onUseMicrosoft,
    this.errorText,
  });

  final OtpLoginState state;

  /// 最近一次提交失败的服务端/网络错误提示（page 持有，内联展示）
  final String? errorText;
  final ValueChanged<String> onSendOtp;
  final ValueChanged<String> onVerify;
  final VoidCallback onResend;
  final VoidCallback onEditStaffCode;
  final VoidCallback onUseMicrosoft;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // TODO(microsoft-auth): 恢复 Microsoft 入口时启用
    // final busy = state is OtpSending || state is OtpVerifying;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Stack(
          children: [
            // 横屏/矮屏时高度不够，卡片内容可滚动而不是溢出
            LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Card(
                        margin: const EdgeInsets.all(Insets.xl),
                        // 登录卡是页面主角，边框用交互描边档——深色下
                        // 发丝线（divider）对比度低会显得"飘"
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.md),
                          side: BorderSide(color: colors.border),
                        ),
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
                                errorText: errorText,
                                onSendOtp: onSendOtp,
                                onVerify: onVerify,
                                onResend: onResend,
                                onEditStaffCode: onEditStaffCode,
                              ),
                              const SizedBox(height: Insets.md),
                              // TODO(microsoft-auth): 后端无 Entra 接口，入口暂时下线；
                              // 恢复时取消注释（onUseMicrosoft 参数已保留）。
                              // TextButton(
                              //   onPressed: busy ? null : onUseMicrosoft,
                              //   child: Text(context.l10n.loginUseMicrosoft),
                              // ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // 必须放最后（z 顶）：Stack hit-test 从上往下命中即停，
            // 放底下会被占满视口的 ScrollView 吃掉点击
            const Positioned(top: 0, right: Insets.sm, child: HeaderActions()),
          ],
        ),
      ),
    );
  }
}
