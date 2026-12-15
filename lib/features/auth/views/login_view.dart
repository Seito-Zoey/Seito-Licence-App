import 'package:flutter/material.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/header_actions.dart';

/// P01 纯展示：navy 底 + 白色表单卡（标题 + Microsoft 登录按钮 + 提示）。
class LoginView extends StatelessWidget {
  const LoginView({
    super.key,
    required this.isSubmitting,
    required this.onLogin,
  });

  final bool isSubmitting;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      backgroundColor: colors.headerBackground,
      body: SafeArea(
        child: Stack(
          children: [
            // navy 底上语言/主题图标强制反白
            Positioned(
              top: 0,
              right: Insets.sm,
              child: IconTheme(
                data: IconThemeData(color: colors.textInverse),
                child: const HeaderActions(),
              ),
            ),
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
                          context.l10n.appSubtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: Insets.xxl),
                        FilledButton.icon(
                          onPressed: isSubmitting ? null : onLogin,
                          icon: isSubmitting
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator.adaptive(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(
                                      colors.textInverse,
                                    ),
                                  ),
                                )
                              : Icon(Icons.login, color: colors.textInverse),
                          label: Text(
                            context.l10n.loginSubmit,
                            style: TextStyle(
                              color: colors.textInverse,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(height: Insets.md),
                        Text(
                          context.l10n.loginHint,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 13,
                          ),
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
