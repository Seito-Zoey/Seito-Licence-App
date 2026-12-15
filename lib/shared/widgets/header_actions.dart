import 'package:flutter/material.dart';

import 'language_switch.dart';
import 'theme_mode_button.dart';

/// AppBar 右侧固定动作组：语言切换 + 主题切换。
/// 各页统一 `actions: const [HeaderActions()]`。
class HeaderActions extends StatelessWidget {
  const HeaderActions({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [LanguageSwitch(), ThemeModeButton()],
    );
  }
}
