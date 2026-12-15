import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../domain/entities/session.dart';

/// P02/P03 会话失效页：按原因显示互踢或 02:00 文案。
/// 已存草稿保留，重登后同步（见 docs/02-state-machines.md §5）。
class SessionExpiredPage extends StatelessWidget {
  const SessionExpiredPage({super.key, required this.reason});

  final SessionEndReason reason;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final message = switch (reason) {
      SessionEndReason.kicked => context.l10n.sessionKicked,
      SessionEndReason.expired0200 => context.l10n.sessionExpired0200,
    };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(Insets.xl),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(Insets.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(Icons.lock_clock, size: 40, color: colors.warning),
                      const SizedBox(height: Insets.lg),
                      Text(
                        context.l10n.sessionTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: Insets.md),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.textRegular),
                      ),
                      const SizedBox(height: Insets.sm),
                      Text(
                        context.l10n.sessionNote,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: Insets.xl),
                      FilledButton(
                        onPressed: () => context.go('/login'),
                        child: Text(context.l10n.sessionRelogin),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
