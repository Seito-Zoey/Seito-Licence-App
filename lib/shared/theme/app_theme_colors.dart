import 'package:flutter/material.dart';

import 'app_palette.dart';

/// 语义色层：字段名用角色，不带颜色词；组件只通过 `context.appColors` 取用。
/// 新增字段固定动作：构造参数 → 字段 → light/dark 值 → props → copyWith → lerp。
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.primary,
    required this.primaryHover,
    required this.primaryPressed,
    required this.primaryDisabled,
    required this.headerBackground,
    required this.success,
    required this.successSurface,
    required this.warning,
    required this.warningSurface,
    required this.danger,
    required this.dangerSurface,
    required this.info,
    required this.infoSurface,
    required this.textPrimary,
    required this.textRegular,
    required this.textSecondary,
    required this.textPlaceholder,
    required this.textInverse,
    required this.onPrimary,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.divider,
    required this.disabledBackground,
    required this.disabledText,
    required this.overlay,
  });

  final Color primary;
  final Color primaryHover;
  final Color primaryPressed;
  final Color primaryDisabled;
  final Color headerBackground;
  final Color success;
  final Color successSurface;
  final Color warning;
  final Color warningSurface;
  final Color danger;
  final Color dangerSurface;
  final Color info;
  final Color infoSurface;
  final Color textPrimary;
  final Color textRegular;
  final Color textSecondary;
  final Color textPlaceholder;

  /// navy 顶栏/品牌深色面上的文字（恒白）。
  final Color textInverse;

  /// primary 按钮面上的文字（M3 onPrimary）：light 白（on blue600），
  /// dark 深 navy（on 浅蓝 blue300——深色 primary 提亮后白字不达 AA）。
  final Color onPrimary;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color divider;
  final Color disabledBackground;
  final Color disabledText;
  final Color overlay;

  static const light = AppThemeColors(
    primary: AppPalette.blue600,
    primaryHover: AppPalette.blue500,
    primaryPressed: AppPalette.blue700,
    primaryDisabled: AppPalette.blue100,
    headerBackground: AppPalette.navy800,
    success: AppPalette.green600,
    successSurface: AppPalette.green50,
    warning: AppPalette.orange600,
    warningSurface: AppPalette.orange50,
    danger: AppPalette.red600,
    dangerSurface: AppPalette.red50,
    info: AppPalette.blue600,
    infoSurface: AppPalette.blue50,
    textPrimary: AppPalette.gray900,
    textRegular: AppPalette.gray700,
    textSecondary: AppPalette.gray500,
    textPlaceholder: AppPalette.gray300,
    textInverse: AppPalette.white,
    onPrimary: AppPalette.white,
    background: AppPalette.gray50,
    surface: AppPalette.white,
    surfaceMuted: AppPalette.gray100,
    border: AppPalette.gray200,
    divider: AppPalette.gray200,
    disabledBackground: AppPalette.gray100,
    disabledText: AppPalette.gray300,
    overlay: AppPalette.overlayLight,
  );

  static const dark = AppThemeColors(
    primary: AppPalette.blue300,
    primaryHover: AppPalette.blue500,
    primaryPressed: AppPalette.blue600,
    primaryDisabled: AppPalette.gray700,
    headerBackground: AppPalette.navy800,
    success: AppPalette.green300,
    successSurface: AppPalette.green900,
    warning: AppPalette.orange300,
    warningSurface: AppPalette.orange900,
    danger: AppPalette.red300,
    dangerSurface: AppPalette.red900,
    info: AppPalette.blue300,
    infoSurface: AppPalette.blue900,
    textPrimary: AppPalette.gray50,
    textRegular: AppPalette.gray200,
    // M3 角色对齐：secondary=onSurfaceVariant 档、placeholder 保证 ≥4.5:1
    textSecondary: AppPalette.gray300,
    textPlaceholder: AppPalette.gray500,
    textInverse: AppPalette.white,
    onPrimary: AppPalette.navy800,
    background: AppPalette.gray950,
    surface: AppPalette.gray850,
    surfaceMuted: AppPalette.gray800,
    // border=交互描边（M3 outline，≥3:1）；divider=装饰发丝线（outlineVariant，低调）
    border: AppPalette.gray500,
    divider: AppPalette.gray600,
    disabledBackground: AppPalette.gray800,
    disabledText: AppPalette.gray500,
    overlay: AppPalette.overlayLight,
  );

  @override
  AppThemeColors copyWith({
    Color? primary,
    Color? primaryHover,
    Color? primaryPressed,
    Color? primaryDisabled,
    Color? headerBackground,
    Color? success,
    Color? successSurface,
    Color? warning,
    Color? warningSurface,
    Color? danger,
    Color? dangerSurface,
    Color? info,
    Color? infoSurface,
    Color? textPrimary,
    Color? textRegular,
    Color? textSecondary,
    Color? textPlaceholder,
    Color? textInverse,
    Color? onPrimary,
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? divider,
    Color? disabledBackground,
    Color? disabledText,
    Color? overlay,
  }) {
    return AppThemeColors(
      primary: primary ?? this.primary,
      primaryHover: primaryHover ?? this.primaryHover,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      primaryDisabled: primaryDisabled ?? this.primaryDisabled,
      headerBackground: headerBackground ?? this.headerBackground,
      success: success ?? this.success,
      successSurface: successSurface ?? this.successSurface,
      warning: warning ?? this.warning,
      warningSurface: warningSurface ?? this.warningSurface,
      danger: danger ?? this.danger,
      dangerSurface: dangerSurface ?? this.dangerSurface,
      info: info ?? this.info,
      infoSurface: infoSurface ?? this.infoSurface,
      textPrimary: textPrimary ?? this.textPrimary,
      textRegular: textRegular ?? this.textRegular,
      textSecondary: textSecondary ?? this.textSecondary,
      textPlaceholder: textPlaceholder ?? this.textPlaceholder,
      textInverse: textInverse ?? this.textInverse,
      onPrimary: onPrimary ?? this.onPrimary,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      disabledBackground: disabledBackground ?? this.disabledBackground,
      disabledText: disabledText ?? this.disabledText,
      overlay: overlay ?? this.overlay,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      primary: Color.lerp(primary, other.primary, t)!,
      primaryHover: Color.lerp(primaryHover, other.primaryHover, t)!,
      primaryPressed: Color.lerp(primaryPressed, other.primaryPressed, t)!,
      primaryDisabled: Color.lerp(primaryDisabled, other.primaryDisabled, t)!,
      headerBackground: Color.lerp(
        headerBackground,
        other.headerBackground,
        t,
      )!,
      success: Color.lerp(success, other.success, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSurface: Color.lerp(dangerSurface, other.dangerSurface, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoSurface: Color.lerp(infoSurface, other.infoSurface, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textRegular: Color.lerp(textRegular, other.textRegular, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textPlaceholder: Color.lerp(textPlaceholder, other.textPlaceholder, t)!,
      textInverse: Color.lerp(textInverse, other.textInverse, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      disabledBackground: Color.lerp(
        disabledBackground,
        other.disabledBackground,
        t,
      )!,
      disabledText: Color.lerp(disabledText, other.disabledText, t)!,
      overlay: Color.lerp(overlay, other.overlay, t)!,
    );
  }
}

extension AppThemeColorsX on BuildContext {
  AppThemeColors get appColors =>
      Theme.of(this).extension<AppThemeColors>() ?? AppThemeColors.light;
}
