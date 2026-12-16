import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';

/// 状态统计胶囊（待處理 X / 已完成 X），可点按筛选：
/// 选中=实色底白字，未选中=白底彩边彩字。
class StatPill extends StatelessWidget {
  const StatPill({
    super.key,
    required this.label,
    required this.color,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          horizontal: Insets.md,
          vertical: Insets.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? color : colors.surface,
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? colors.textInverse : color,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
