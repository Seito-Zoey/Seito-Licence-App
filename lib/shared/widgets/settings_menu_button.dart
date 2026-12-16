import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../l10n/language_file_codec.dart';
import '../l10n/l10n_x.dart';
import '../l10n/locale_cubit.dart';
import '../theme/app_theme_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/theme_mode_cubit.dart';

/// 深层页 AppBar 动作：⚙ 设置下拉——「語言」行（右显当前语言 + `>`，
/// 点开底部选择面板）+「主題」行（右侧 Switch 切深浅色）。
/// 与 Call-Flow「我的」页同款交互。主 tab 的账户菜单（`AccountActions`）
/// 复用 [settingsMenuEntries] + [handleSettingsMenuSelection]，不要复制条目。
class SettingsMenuButton extends StatelessWidget {
  const SettingsMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: '',
      position: PopupMenuPosition.under,
      // 下移整道菜單，完全落在 AppBar 之下、不遮顶栏
      offset: const Offset(0, 0),
      constraints: const BoxConstraints(maxWidth: 280),
      icon: const Icon(Icons.settings_outlined),
      onSelected: (value) => handleSettingsMenuSelection(context, value),
      itemBuilder: settingsMenuEntries,
    );
  }
}

/// 「🌐 語言 + 当前语言 + >」「🎨 主題 + Switch」两行。
List<PopupMenuEntry<String>> settingsMenuEntries(BuildContext context) {
  final l10n = context.l10n;
  final colors = context.appColors;
  final current = Localizations.localeOf(context);
  final isDark = switch (context.read<ThemeModeCubit>().state) {
    ThemeMode.dark => true,
    ThemeMode.light => false,
    ThemeMode.system =>
      MediaQuery.platformBrightnessOf(context) == Brightness.dark,
  };

  const hPad = EdgeInsets.symmetric(horizontal: Insets.md);

  return [
    PopupMenuItem<String>(
      value: 'lang:pick',
      padding: hPad,
      child: Row(
        children: [
          Icon(Icons.language, size: 18, color: colors.textRegular),
          const SizedBox(width: Insets.sm),
          Expanded(
            child: Text(
              l10n.langTitle,
              style: TextStyle(color: colors.textPrimary, fontSize: 14),
            ),
          ),
          Text(
            _langShort(current),
            style: TextStyle(color: colors.primary, fontSize: 13),
          ),
          Icon(Icons.chevron_right, size: 18, color: colors.textSecondary),
        ],
      ),
    ),
    PopupMenuItem<String>(
      value: 'theme:toggle',
      padding: hPad,
      child: Row(
        children: [
          // 图标表示点击后会切到的模式：浅色下显示月亮（去深色），反之太阳
          Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            size: 18,
            color: colors.textRegular,
          ),
          const SizedBox(width: Insets.sm),
          Expanded(
            child: Text(
              l10n.themeToggle,
              style: TextStyle(color: colors.textPrimary, fontSize: 14),
            ),
          ),
          if (isDark) Icon(Icons.check, size: 18, color: colors.primary),
        ],
      ),
    ),
  ];
}

/// 设置菜单统一动作分发（'logout' 由 AccountActions 先拦）。
void handleSettingsMenuSelection(BuildContext context, String value) {
  switch (value) {
    case 'lang:pick':
      _showLanguageSheet(context);
    case 'theme:toggle':
      context.read<ThemeModeCubit>().toggle(
        MediaQuery.platformBrightnessOf(context),
      );
  }
}

/// 语言底部选择面板（Call-Flow「我的」同款）：标题 + 三语言原文名，当前打勾。
void _showLanguageSheet(BuildContext context) {
  final current = Localizations.localeOf(context);
  final cubit = context.read<LocaleCubit>();
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetCtx) {
      final colors = sheetCtx.appColors;
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              sheetCtx.l10n.langTitle,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: Insets.sm),
            for (final locale in LanguageFileCodec.supportedLocales)
              ListTile(
                title: Text(LanguageFileCodec.nativeName(locale)),
                trailing: locale == current
                    ? Icon(Icons.check, color: colors.primary)
                    : null,
                onTap: () {
                  cubit.setLocale(locale);
                  Navigator.of(sheetCtx).pop();
                },
              ),
            const SizedBox(height: Insets.sm),
          ],
        ),
      );
    },
  );
}

/// 菜单行右侧显示的语言短名（繁 / 简 / EN）。
String _langShort(Locale locale) =>
    switch (LanguageFileCodec.fileValueForLocale(locale)) {
      LanguageFileCodec.traditionalChinese => '繁',
      LanguageFileCodec.simplifiedChinese => '简',
      _ => 'EN',
    };
