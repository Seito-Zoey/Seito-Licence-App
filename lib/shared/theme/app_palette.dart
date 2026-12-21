import 'package:flutter/material.dart';

/// 调色板：全项目唯一允许出现 `Color(0x...)` / `Colors.*` 的文件。
/// 命名 = 色相 + 明度档位（50 最浅、900 最深）。
/// PRD 关键色：顶栏 navy #0F3557、背景 #F4F7FA、主按钮 #0D63A5、危险 #D32F2F。
abstract final class AppPalette {
  // ── navy：顶栏专用 ────────────────────────────────
  static const navy800 = Color(0xFF0F3557);

  // ── blue：品牌主色 ────────────────────────────────
  static const blue50 = Color(0xFFE7F1FA);
  static const blue100 = Color(0xFFC7DEF2);
  static const blue300 = Color(0xFF5FA8DE);
  static const blue500 = Color(0xFF1D7DC0);
  static const blue600 = Color(0xFF0D63A5);
  static const blue700 = Color(0xFF0A4F85);
  static const blue800 = Color(0xFF083D66);

  // ── green：成功 / 有预订时间 ──────────────────────
  static const green50 = Color(0xFFE8F5EA);
  static const green300 = Color(0xFF81C784);
  static const green600 = Color(0xFF2E7D32);

  // ── orange：警告 / 预订非今日 ─────────────────────
  static const orange50 = Color(0xFFFFF6E5);
  static const orange300 = Color(0xFFFFC94D);
  static const orange600 = Color(0xFFE6A23C);

  // ── red：危险 / 紧急 ──────────────────────────────
  static const red50 = Color(0xFFFBEBEB);
  static const red300 = Color(0xFFE57373);
  static const red600 = Color(0xFFD32F2F);

  // ── gray：中性 ────────────────────────────────────
  static const gray50 = Color(0xFFF4F7FA);
  static const gray100 = Color(0xFFEBEFF3);
  static const gray200 = Color(0xFFE4E7ED);
  static const gray300 = Color(0xFFC0C4CC);
  static const gray500 = Color(0xFF909399);
  // dark 发丝线专用档（M3 outlineVariant 等价物）：分割线在深底上可见但低调
  static const gray600 = Color(0xFF484B53);
  static const gray700 = Color(0xFF606266);
  static const gray900 = Color(0xFF303133);

  // ── dark 模式专用：深背景 / 深色提示面 ─────────────
  static const gray800 = Color(0xFF242628);
  static const gray850 = Color(0xFF1A1B1E);
  static const gray950 = Color(0xFF121317);
  static const blue900 = Color(0xFF0E2A3F);
  static const green900 = Color(0xFF1E3D22);
  static const orange900 = Color(0xFF3D2E14);
  static const red900 = Color(0xFF3D1A1A);

  // ── 单色素 ────────────────────────────────────────
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);
  static const transparent = Color(0x00000000);
  static const overlayLight = Color(0x66000000);
}
