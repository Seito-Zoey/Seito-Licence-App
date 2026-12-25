import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/account_actions.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../bloc/orders_cubit.dart';
import '../domain/entities/repair_sheet.dart';
import '../domain/repositories/orders_repository.dart';

/// P25 底部「工單」tab：最近 10 張已完成維修單，由新至舊。
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          OrdersCubit(repository: context.read<OrdersRepository>())..load(),
      child: const _OrdersView(),
    );
  }
}

class _OrdersView extends StatelessWidget {
  const _OrdersView();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final l10n = context.l10n;
    return Scaffold(
      appBar: CommonAppBar(
        title: l10n.ordersTitle,
        showBack: false,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: Insets.sm),
            child: AccountActions(),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<OrdersCubit, OrdersState>(
          builder: (context, state) => switch (state) {
            OrdersLoading() =>
              const Center(child: CircularProgressIndicator.adaptive()),
            OrdersFailure(:final failure) => Center(
              child: Text(
                context.messageForFailure(failure),
                style: TextStyle(color: colors.textRegular),
              ),
            ),
            OrdersReady(:final sheets) =>
              sheets.isEmpty
              ? Center(
                  child: Text(
                    l10n.ordersEmpty,
                    style: TextStyle(color: colors.textSecondary),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(Insets.lg),
                  children: [
                    Text(
                      l10n.ordersRecent10,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: Insets.sm),
                    for (final s in sheets) _SheetCard(sheet: s),
                  ],
                ),
          },
        ),
      ),
    );
  }
}

/// SR 編號 + 日期星期 + 到場/離場時間 + 客戶名稱（P25 卡片字段）。
class _SheetCard extends StatelessWidget {
  const _SheetCard({required this.sheet});

  final RepairSheet sheet;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final dateWeek = DateFormat('d/M/yyyy (EEE)', locale);
    final hm = DateFormat('HH:mm');
    return Card(
      margin: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: InkWell(
        onTap: () =>
            context.push('/orders/sheet/${sheet.sheetNo}', extra: sheet),
        child: Padding(
          padding: const EdgeInsets.all(Insets.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      sheet.sheetNo,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    dateWeek.format(sheet.repairDate),
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                sheet.clientName,
                style: TextStyle(color: colors.textRegular, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                '${l10n.ordersArriveAt}: '
                '${sheet.arrivedAt == null ? '-' : hm.format(sheet.arrivedAt!)}'
                '   ${l10n.ordersLeftAt}: '
                '${sheet.leftAt == null ? '-' : hm.format(sheet.leftAt!)}',
                style: TextStyle(color: colors.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
