import 'package:flutter/material.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/header_actions.dart';

/// P01 纯展示：PRD 主背景 #F4F7FA + 白色表单卡。
/// 默认登录方式为電郵驗證碼（主按钮），Microsoft 为次选——后续可只保留一种。
class LoginView extends StatelessWidget {
  const LoginView({
    super.key,
    required this.isSubmitting,
    required this.onUseOtp,
    required this.onLogin,
  });

  final bool isSubmitting;
  final VoidCallback onUseOtp;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final l10n = context.l10n;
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
                          l10n.appName,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: Insets.sm),
                        Text(
                          l10n.appSubtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: Insets.xl),
                        FilledButton.icon(
                          onPressed: onUseOtp,
                          icon: Icon(
                            Icons.mail_outline,
                            color: colors.textInverse,
                          ),
                          label: Text(
                            l10n.loginUseOtp,
                            style: TextStyle(
                              color: colors.textInverse,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(height: Insets.sm),
                        // TODO(microsoft-auth): 后端无 Entra 接口，入口暂时下线；
                        // 恢复时取消注释（onLogin / isSubmitting / loginHint 已保留）。
                        // OutlinedButton.icon(
                        //   onPressed: isSubmitting ? null : onLogin,
                        //   icon: isSubmitting
                        //       ? SizedBox(
                        //           width: 18,
                        //           height: 18,
                        //           child: CircularProgressIndicator.adaptive(
                        //             strokeWidth: 2,
                        //             valueColor: AlwaysStoppedAnimation(
                        //               colors.primary,
                        //             ),
                        //           ),
                        //         )
                        //       : const Icon(Icons.login),
                        //   label: Text(
                        //     l10n.loginUseMicrosoft,
                        //     style: const TextStyle(fontSize: 16),
                        //   ),
                        // ),
                        // const SizedBox(height: Insets.md),
                        // Text(
                        //   l10n.loginHint,
                        //   textAlign: TextAlign.center,
                        //   style: TextStyle(
                        //     color: colors.textSecondary,
                        //     fontSize: 13,
                        //   ),
                        // ),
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
