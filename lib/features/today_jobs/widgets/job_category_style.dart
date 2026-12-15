import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme_colors.dart';
import '../domain/entities/job_category.dart';

/// 5 色分类 → 语义色（边框/底色同色系）。
/// 只做「分类→语义色」映射，不含业务逻辑；颜色本身只在 palette/semantic 层。
({Color accent, Color surface}) jobCategoryStyle(
  AppThemeColors colors,
  JobCategory category,
) => switch (category) {
  JobCategory.urgent => (accent: colors.danger, surface: colors.dangerSurface),
  JobCategory.bookedToday => (
    accent: colors.success,
    surface: colors.successSurface,
  ),
  JobCategory.noMa => (accent: colors.info, surface: colors.infoSurface),
  JobCategory.bookedFuture => (
    accent: colors.warning,
    surface: colors.warningSurface,
  ),
  JobCategory.normal => (accent: colors.textSecondary, surface: colors.surface),
};
