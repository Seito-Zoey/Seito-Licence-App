import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../shared/l10n/l10n_x.dart';

/// 底部导航壳：主頁 / 工單 / 零件 三个分支（PRD P04/P25 + P10）。
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: context.l10n.tabHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long),
            label: context.l10n.tabOrders,
          ),
          // TODO(ui): 暂时隐藏零件页签，恢复时取消注释即可
          // NavigationDestination(
          //   icon: const Icon(Icons.build_circle_outlined),
          //   selectedIcon: const Icon(Icons.build_circle),
          //   label: context.l10n.tabParts,
          // ),
        ],
      ),
    );
  }
}
