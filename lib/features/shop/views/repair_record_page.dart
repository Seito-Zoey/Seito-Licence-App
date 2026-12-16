import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../bloc/record_detail_cubit.dart';
import '../domain/repositories/shop_repository.dart';
import '../../../shared/widgets/settings_menu_button.dart';
import '../../../shared/widgets/app_back_button.dart';

/// P09：硬件维修单唯读详情——單號/型號/SN + Problem/Problem set/
/// Problem cause/Solution/Remark 五栏。
class RepairRecordPage extends StatelessWidget {
  const RepairRecordPage({super.key, required this.recordId});

  final String recordId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => RecordDetailCubit(
        shopRepository: context.read<ShopRepository>(),
        recordId: recordId,
      ),
      child: const _RecordDetailView(),
    );
  }
}

class _RecordDetailView extends StatelessWidget {
  const _RecordDetailView();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.shopRecordTitle),
        actions: const [SettingsMenuButton()],
      ),
      body: SafeArea(
        child: BlocBuilder<RecordDetailCubit, RecordDetailState>(
          builder: (context, state) => switch (state) {
            RecordDetailLoading() => const Center(
              child: CircularProgressIndicator.adaptive(),
            ),
            RecordDetailNotFound() => Center(
              child: Text(
                context.l10n.shopRecordsEmpty,
                style: TextStyle(color: colors.textSecondary, fontSize: 14),
              ),
            ),
            RecordDetailFailure(:final failure) => Center(
              child: Text(
                context.messageForFailure(failure),
                style: TextStyle(color: colors.textRegular, fontSize: 14),
              ),
            ),
            RecordDetailReady(:final record) => ListView(
              padding: const EdgeInsets.all(Insets.lg),
              children: [
                Text(
                  record.recordNo,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: Insets.xs),
                Text(
                  '${DateFormat('yyyy-MM-dd HH:mm').format(record.repairAt)}'
                  '${record.hardwareName == null ? '' : ' · ${record.hardwareName}'}',
                  style: TextStyle(color: colors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: Insets.lg),
                for (final row in [
                  (context.l10n.shopRecordFieldModel, record.modelNo ?? '—'),
                  (context.l10n.shopRecordFieldSn, record.sn ?? '—'),
                  (context.l10n.shopRecordFieldProblem, record.problem ?? '—'),
                  (
                    context.l10n.shopRecordFieldProblemSet,
                    record.problemSet ?? '—',
                  ),
                  (
                    context.l10n.shopRecordFieldProblemCause,
                    record.problemCause ?? '—',
                  ),
                  (
                    context.l10n.shopRecordFieldSolution,
                    record.solution ?? '—',
                  ),
                  (context.l10n.shopRecordFieldRemark, record.remark ?? '—'),
                ])
                  _Field(label: row.$1, value: row.$2),
              ],
            ),
          },
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: colors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: Insets.xs),
          Text(
            value,
            style: TextStyle(color: colors.textPrimary, fontSize: 14),
          ),
          const Divider(height: Insets.lg),
        ],
      ),
    );
  }
}
