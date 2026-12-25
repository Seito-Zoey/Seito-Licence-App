import 'package:flutter/material.dart';

import 'app_back_button.dart';
import 'settings_menu_button.dart';

/// 全 App 统一头部栏：navy 底 + 白字（appBarTheme 定义）。
/// 子页默认 `AppBackButton` 返回 + `SettingsMenuButton`（设置菜单）；
/// 根页（今日 Call / 工单列表 / 登录）传 `showBack: false` +
/// 自定义 actions（`AccountActions` / `HeaderActions`）。
/// 标题文本由各页传（l10n / 店名 / 单号），组件不管内容来源。
class CommonAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CommonAppBar({
    super.key,
    required this.title,
    this.showBack = true,
    this.actions = const [SettingsMenuButton()],
  });

  final String title;

  /// 子页 true → leading `AppBackButton`；根页 false → 无返回键，
  /// 并压住 AppBar 自动推断返回（canPop 时也不会冒出箭头）。
  final bool showBack;

  /// 右侧动作组；默认为设置菜单，特殊页可整体替换。
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: showBack ? const AppBackButton() : null,
      automaticallyImplyLeading: showBack,
      title: Text(title),
      actions: actions,
    );
  }
}
