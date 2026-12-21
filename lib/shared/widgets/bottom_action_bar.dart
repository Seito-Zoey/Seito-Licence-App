import 'package:flutter/material.dart';

import '../theme/app_theme_colors.dart';
import '../theme/app_tokens.dart';

/// 页底固定操作条：白底 + 顶部 0.6px 分隔线（港风功能底条）。
/// 用于各页底部主按钮区，替换裸 `Padding(Insets.lg)`。
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.divider, width: 0.6)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: Insets.lg,
        vertical: Insets.md,
      ),
      child: child,
    );
  }
}
