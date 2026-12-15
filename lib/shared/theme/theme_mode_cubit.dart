import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 主题模式切换（纯本地 UI 态 → Cubit）。
/// 持久化 shared_preferences key `app.theme_mode`，值 = system/light/dark。
class ThemeModeCubit extends Cubit<ThemeMode> {
  ThemeModeCubit() : super(ThemeMode.system) {
    _restore();
  }

  static const _prefsKey = 'app.theme_mode';

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final mode = switch (prefs.getString(_prefsKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => null,
    };
    if (mode != null) emit(mode);
  }

  Future<void> setMode(ThemeMode mode) async {
    emit(mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, mode.name);
  }

  /// 普通 ↔ 黑夜 二态切换；system 态按当前平台亮度决定落到哪一侧。
  void toggle(Brightness platformBrightness) {
    final isDark = switch (state) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => platformBrightness == Brightness.dark,
    };
    setMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }
}
