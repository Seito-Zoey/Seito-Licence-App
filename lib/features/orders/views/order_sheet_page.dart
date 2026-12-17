import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/settings_menu_button.dart';
import '../../repair/widgets/repair_labels.dart';
import '../domain/entities/repair_sheet.dart';

/// P26 维修单唯读详情：顶部 READ ONLY 蓝标，
/// 版型沿用临时维修工作单（设备卡 + 5 问题栏 + 特别费用 + 签署资料）。
class OrderSheetPage extends StatelessWidget {
  const OrderSheetPage({super.key, required this.sheet});

  final RepairSheet sheet;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final hm = DateFormat('HH:mm');
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.ordersSheetTitle),
        actions: const [SettingsMenuButton()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Insets.lg),
          children: [
            // READ ONLY 藍色標籤
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Insets.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.info.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(Radii.sm),
                  border: Border.all(color: colors.info),
                ),
                child: Text(
                  'READ ONLY',
                  style: TextStyle(
                    color: colors.info,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: Insets.sm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Insets.md),
                child: Column(
                  children: [
                    _row(context, sheet.sheetNo, sheet.clientName),
                    _row(
                      context,
                      context.l10n.ordersArriveAt,
                      sheet.arrivedAt == null
                          ? '-'
                          : hm.format(sheet.arrivedAt!),
                    ),
                    _row(
                      context,
                      context.l10n.ordersLeftAt,
                      sheet.leftAt == null ? '-' : hm.format(sheet.leftAt!),
                    ),
                    if (sheet.staffName != null)
                      _row(
                        context,
                        context.l10n.ordersStaff,
                        sheet.staffName!,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Insets.lg),
            for (final hw in sheet.hardwares) _HwCard(hw: hw),
            if (sheet.fees.isNotEmpty) ...[
              const SizedBox(height: Insets.lg),
              Text(
                context.l10n.signPreviewFees,
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: Insets.sm),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Insets.md),
                  child: Column(
                    children: [
                      for (final f in sheet.fees)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  feeCategoryLabel(context, f.category),
                                  style: TextStyle(
                                    color: colors.textRegular,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Text(
                                '\$${NumberFormat('#,##0').format(f.amount)}',
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (sheet.signeeName != null) ...[
              const SizedBox(height: Insets.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Insets.md),
                  child: Column(
                    children: [
                      _row(
                        context,
                        context.l10n.signName,
                        '${sheet.signeeName}'
                        '${sheet.signeeRole != null ? ' / ${sheet.signeeRole}' : ''}',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: TextStyle(color: colors.textSecondary, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: colors.textPrimary, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _HwCard extends StatelessWidget {
  const _HwCard({required this.hw});

  final SheetHardware hw;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    Widget line(String label, String? value) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: TextStyle(color: colors.textSecondary, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value ?? '-',
              style: TextStyle(color: colors.textRegular, fontSize: 13),
            ),
          ),
        ],
      ),
    );
    return Card(
      margin: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: Padding(
        padding: const EdgeInsets.all(Insets.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hw.name == null ? hw.modelNo : '${hw.modelNo} ${hw.name}',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'SN: ${hw.sn}',
              style: TextStyle(color: colors.textSecondary, fontSize: 12),
            ),
            line(context.l10n.shopRecordFieldProblem, hw.problem),
            line(context.l10n.shopRecordFieldProblemSet, hw.problemSet),
            line(context.l10n.shopRecordFieldProblemCause, hw.problemCause),
            line(context.l10n.shopRecordFieldSolution, hw.solution),
            line(context.l10n.shopRecordFieldRemark, hw.remark),
          ],
        ),
      ),
    );
  }
}
