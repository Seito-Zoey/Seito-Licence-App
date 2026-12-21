import 'package:flutter/widgets.dart';

/// 持久化语言值与 [Locale] 的双向映射，
/// 沿用公司惯用值：`ENG` / `SCHIN` / `TCHIN`（存 SharedPreferences）。
/// 文案本身走官方 ARB + gen-l10n，本类只管 locale 编码与回退。
class LanguageFileCodec {
  const LanguageFileCodec._();

  static const String english = 'ENG';
  static const String simplifiedChinese = 'SCHIN';
  static const String traditionalChinese = 'TCHIN';

  /// 支持的语言列表，与 MaterialApp.supportedLocales 保持一致。
  /// 首项即默认语言：港澳为主市场，默认繁体。
  static const List<Locale> supportedLocales = <Locale>[
    Locale('zh', 'TW'), // 繁體中文（默認）
    Locale('zh', 'CN'), // 简体中文
    Locale('en', 'US'), // English
  ];

  /// 语言选择菜单展示原文名。
  static String nativeName(Locale locale) {
    switch (locale.countryCode) {
      case 'CN':
        return '简体中文';
      case 'TW':
        return '繁體中文';
      default:
        return 'English';
    }
  }

  /// [Locale] → 语言文件名；无法识别时回退繁体。
  /// 港澳 zh_HK / zh_MO 归到繁体。
  static String fileValueForLocale(Locale locale) {
    switch (locale.languageCode) {
      case 'en':
        return english;
      case 'zh':
        return locale.countryCode == 'CN' || locale.scriptCode == 'Hans'
            ? simplifiedChinese
            : traditionalChinese;
      default:
        return traditionalChinese;
    }
  }

  /// [Locale] → 服务端语言值（`zh-CN` / `zh-TW` / `en`，见 api guide §1.3）。
  /// 规则与 [fileValueForLocale] 一致：zh_HK/MO 归 zh-TW，其余 zh_* 归 zh-CN。
  static String apiValueForLocale(Locale locale) =>
      switch (fileValueForLocale(locale)) {
        english => 'en',
        simplifiedChinese => 'zh-CN',
        _ => 'zh-TW',
      };

  /// 语言文件名 → [Locale]；无法识别时返回 null。
  static Locale? localeForFileValue(String? value) {
    switch ((value ?? '').trim().toUpperCase()) {
      case english:
        return const Locale('en', 'US');
      case simplifiedChinese:
        return const Locale('zh', 'CN');
      case traditionalChinese:
        return const Locale('zh', 'TW');
      default:
        return null;
    }
  }
}
