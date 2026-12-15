import 'package:bloc/bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'language_file_codec.dart';

/// 语言切换（纯本地 UI 态 → Cubit）。null = 跟随系统。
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
