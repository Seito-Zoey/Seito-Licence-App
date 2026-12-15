import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';

/// 状态统计胶囊（待處理 X / 已完成 X）。
class StatPill extends StatelessWidget {
  const StatPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Insets.md,
        vertical: Insets.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
