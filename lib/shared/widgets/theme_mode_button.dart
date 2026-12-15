import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../l10n/l10n_x.dart';
import '../theme/app_theme_colors.dart';
import '../theme/theme_mode_cubit.dart';

/// 主题切换图标键：普通 ↔ 黑夜 二态。
/// 图标颜色默认取 IconTheme（AppBar 内自动为 textInverse）。
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final iconColor =
        color ?? IconTheme.of(context).color ?? context.appColors.textSecondary;
    return BlocBuilder<ThemeModeCubit, ThemeMode>(
      builder: (context, mode) {
        final isDark = switch (mode) {
          ThemeMode.dark => true,
          ThemeMode.light => false,
          ThemeMode.system =>
            MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        };
        return IconButton(
          tooltip: context.l10n.themeToggle,
          onPressed: () => context.read<ThemeModeCubit>().toggle(
            MediaQuery.platformBrightnessOf(context),
          ),
          icon: Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            color: iconColor,
          ),
        );
      },
    );
  }
}
