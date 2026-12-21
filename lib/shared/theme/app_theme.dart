import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'app_theme_colors.dart';
import 'app_tokens.dart';

/// 把语义色装配到 Material 主题。组件主题（AppBar/Card/Button/Dialog…）在这里统一。
abstract final class AppTheme {
  static ThemeData light() => _build(AppThemeColors.light);

  static ThemeData dark() => _build(AppThemeColors.dark);

  /// 深色小字光晕补偿：浅字在暗底视觉上变细发虚，≤titleMedium 档字重
  /// w400→w500（iOS/M3 dark 的通行做法）。大标题不受影响。
  static TextTheme get _darkTextTheme {
    const bump = TextStyle(fontWeight: FontWeight.w500);
    final t = Typography.material2021().white;
    return t.copyWith(
      titleMedium: t.titleMedium?.merge(bump),
      bodyLarge: t.bodyLarge?.merge(bump),
      bodyMedium: t.bodyMedium?.merge(bump),
      bodySmall: t.bodySmall?.merge(bump),
      labelLarge: t.labelLarge?.merge(bump),
      labelMedium: t.labelMedium?.merge(bump),
      labelSmall: t.labelSmall?.merge(bump),
    );
  }

  static ThemeData _build(AppThemeColors c) {
    final isDark = c == AppThemeColors.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.blue600,
      brightness: isDark ? Brightness.dark : Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      textTheme: isDark ? _darkTextTheme : null,
      colorScheme: scheme.copyWith(
        primary: c.primary,
        onPrimary: c.onPrimary,
        surface: c.background,
        error: c.danger,
      ),
      scaffoldBackgroundColor: c.background,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.headerBackground,
        foregroundColor: c.textInverse,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: c.textInverse,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          side: BorderSide(color: c.divider),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(ControlSize.button),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.sm),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          // 高度固定、最小宽 64：Size.fromHeight 的宽=∞ 会在 Row 等
          // 无界宽度场景直接布局崩溃
          minimumSize: const Size(64, ControlSize.button),
          foregroundColor: c.primary,
          side: BorderSide(color: c.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.sm),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.divider, thickness: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.infoSurface,
        height: ControlSize.navBar,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 12, color: c.textRegular),
        ),
      ),
    );
  }
}
