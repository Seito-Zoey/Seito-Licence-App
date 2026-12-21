import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/shared/theme/app_theme_colors.dart';

/// 深色 token 的 WCAG 对比度护栏（B+C 规范版验收）：
/// 正文/辅助文字 ≥4.5:1（AA），交互描边 ≥3:1，发丝线可见但低调。
double _luminance(Color c) {
  double ch(double v) {
    final s = v / 255.0;
    return s <= 0.03928 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * ch(c.r * 255) + 0.7152 * ch(c.g * 255) + 0.0722 * ch(c.b * 255);
}

double _contrast(Color a, Color b) {
  final l1 = _luminance(a);
  final l2 = _luminance(b);
  final hi = math.max(l1, l2);
  final lo = math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  const dark = AppThemeColors.dark;

  for (final (name, color) in [
    ('textPrimary', dark.textPrimary),
    ('textRegular', dark.textRegular),
    ('textSecondary', dark.textSecondary),
    ('textPlaceholder', dark.textPlaceholder),
  ]) {
    test('dark $name 在 surface/background 上 ≥4.5:1', () {
      expect(_contrast(color, dark.surface), greaterThanOrEqualTo(4.5));
      expect(_contrast(color, dark.background), greaterThanOrEqualTo(4.5));
    });
  }

  test('dark onPrimary 在 primary 按钮面上 ≥4.5:1', () {
    expect(_contrast(dark.onPrimary, dark.primary), greaterThanOrEqualTo(4.5));
  });

  test('light onPrimary 在 primary 按钮面上 ≥4.5:1', () {
    const light = AppThemeColors.light;
    expect(_contrast(light.onPrimary, light.primary), greaterThanOrEqualTo(4.5));
  });

  test('dark border（交互描边）≥3:1', () {
    expect(_contrast(dark.border, dark.surface), greaterThanOrEqualTo(3.0));
    expect(_contrast(dark.border, dark.background), greaterThanOrEqualTo(3.0));
  });

  test('dark divider（发丝线）可见但明显低于交互描边', () {
    final d = _contrast(dark.divider, dark.surface);
    expect(d, greaterThanOrEqualTo(1.5));
    expect(d, lessThan(_contrast(dark.border, dark.surface)));
  });
}
