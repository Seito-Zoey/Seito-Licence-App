import 'package:flutter/material.dart';

import '../l10n/l10n_x.dart';
import '../theme/app_tokens.dart';
import 'account_actions.dart';
import 'header_actions.dart';

/// 全局顶部栏：品牌名 + 语言/主题切换 + 账户菜单。
/// 纯展示，状态全部来自现有 Provider（AuthBloc / ThemeModeCubit），不引入自己的 Bloc。
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(context.l10n.appName),
      actions: const [
        HeaderActions(),
        Padding(
          padding: EdgeInsets.only(right: Insets.sm),
          child: AccountActions(),
        ),
      ],
    );
  }
}
