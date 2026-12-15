import 'package:flutter/material.dart';

import '../../../shared/widgets/app_top_bar.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';

/// P25 底部「工單」tab：最近 10 張維修單（骨架占位）。
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // TODO(frontend): 接 /orders/recent 列表 + 唯读详情页（P25/P26）
    return Scaffold(
      appBar: const AppTopBar(),
      body: SafeArea(
        child: Center(
          child: Text(
            context.l10n.ordersEmpty,
            style: TextStyle(color: colors.textSecondary),
          ),
        ),
      ),
    );
  }
}
