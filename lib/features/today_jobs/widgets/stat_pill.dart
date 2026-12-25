import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';

/// 状态统计按钮（待處理 X / 已完成 X），可点按筛选：
/// 选中=浅底+彩边+彩字（与工单卡片同款 accent/surface 语义与圆角），
/// 未选中=白底彩边彩字。
class StatPill extends StatelessWidget {
  const StatPill({
    super.key,
    required this.label,
    required this.color,
    required this.surfaceColor,
    this.selected = false,
    this.onTap,
  });

  final String label;

  /// 语义色（边框/文字），对应卡片 accent。
  final Color color;

  /// 选中态浅底，对应卡片 surface（warningSurface / successSurface…）。
  final Color surfaceColor;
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
          vertical: Insets.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? surfaceColor : colors.surface,
          border: Border.all(color: color, width: 1.2),
          // 与工单卡片同一圆角
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
