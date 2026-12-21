import 'package:bloc/bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'language_file_codec.dart';

/// 语言切换（纯本地 UI 态 → Cubit）。null = 未选择，UI 层预设繁中
/// （不跟随系统；切换器只有 繁/简/EN 三项，无"跟随系统"项）。
/// TODO(api): 预留——若服务端日后提供账号语言字段/接口，登录后以服务端值
/// 回填 [setLocale]；目前接口没有，初始语言由前端预设。
/// 持久化 shared_preferences key `app.locale`，值 = ENG/SCHIN/TCHIN。
class LocaleCubit extends Cubit<Locale?> {
  LocaleCubit() : super(null) {
    _restore();
  }

  static const _prefsKey = 'app.locale';

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final locale = LanguageFileCodec.localeForFileValue(
      prefs.getString(_prefsKey),
    );
    if (locale != null) {
      emit(locale);
    }
  }

  Future<void> setLocale(Locale? locale) async {
    emit(locale);
    final prefs = await SharedPreferences.getInstance();
    if (locale == null) {
      await prefs.remove(_prefsKey);
    } else {
      await prefs.setString(
        _prefsKey,
        LanguageFileCodec.fileValueForLocale(locale),
      );
    }
  }
}
