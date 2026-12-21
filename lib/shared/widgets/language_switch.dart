import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../l10n/l10n_x.dart';
import '../l10n/language_file_codec.dart';
import '../l10n/locale_cubit.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme_colors.dart';
import '../theme/app_tokens.dart';

/// 语言分段开关：默认收起只显示一个语言图标；点击后向左展开成「繁 / 简 / EN」
/// 三段，选中后自动收起（再点当前项也会收起）。选择一步完成。
/// 图标颜色默认取 IconTheme（AppBar 内自动为 textInverse），可用 [color] 覆盖。
class LanguageSwitch extends StatefulWidget {
  const LanguageSwitch({super.key, this.color});

  final Color? color;

  /// 语言文件值 → 展开后分段上的短标签。
  static const _labels = {'TCHIN': '繁', 'SCHIN': '简', 'ENG': 'EN'};

  @override
  State<LanguageSwitch> createState() => _LanguageSwitchState();
}

class _LanguageSwitchState extends State<LanguageSwitch> {
  bool _open = false;

  String _short(Locale l) =>
      LanguageSwitch._labels[LanguageFileCodec.fileValueForLocale(l)] ??
      l.languageCode.toUpperCase();

  void _pick(Locale l) {
    if (l != Localizations.localeOf(context)) {
      context.read<LocaleCubit>().setLocale(l);
    }
    setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final iconColor =
        widget.color ?? IconTheme.of(context).color ?? colors.textSecondary;
    final current = Localizations.localeOf(context);
    return Tooltip(
      message: context.l10n.langTitle,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        alignment: Alignment.centerRight,
        // 固定 48 高并垂直居中：与 IconButton 同一条水平中线，展开前后不跳动
        child: SizedBox(
          height: ControlSize.touchTarget,
          child: Center(
            child: _open
                ? Container(
                    height: 32,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Radii.lg),
                      border: Border.all(color: colors.divider, width: 0.6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final locale in LanguageFileCodec.supportedLocales)
                          _Segment(
                            label: _short(locale),
                            selected: locale == current,
                            selectedColor: colors.primary,
                            idleColor: iconColor,
                            onTap: () => _pick(locale),
                          ),
                      ],
                    ),
                  )
                : GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _open = true),
                    child: Padding(
                      // 24 图标 + 12×2 = 48×48，与 IconButton 同大
                      padding: const EdgeInsets.all(Insets.md),
                      child: Icon(
                        Icons.language,
                        size: ControlSize.icon,
                        color: iconColor,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.idleColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color selectedColor;
  final Color idleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          constraints: const BoxConstraints(minWidth: 36),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? colors.textInverse : AppPalette.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              // 选中：白底主题色字；未选中：透明底跟图标色（AppBar 内为白）
              color: selected ? selectedColor : idleColor,
            ),
          ),
        ),
      ),
    );
  }
}
