import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/widgets/failure_snack_bar.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../bloc/repair_draft_bloc.dart';
import '../bloc/repair_draft_event.dart';
import '../bloc/repair_draft_state.dart';
import '../domain/entities/repair_draft.dart';
import '../domain/entities/special_fee.dart';
import '../widgets/draft_hardware_card.dart';
import '../widgets/repair_labels.dart';
import '../../../shared/widgets/settings_menu_button.dart';
import '../../../shared/widgets/bottom_action_bar.dart';
import '../../../shared/widgets/confirm_dialog_actions.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/dashed_border_card.dart';

/// P12 repair execution: hardware list + special fees + charge name.
/// RepairDraftBloc is provided by the repair ShellRoute (shared).
class RepairPage extends StatelessWidget {
  const RepairPage({super.key, required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RepairDraftBloc, RepairDraftState>(
      listenWhen: (p, c) => c is RepairDraftReady && c.notice != null && p != c,
      listener: (context, state) {
        final notice = (state as RepairDraftReady).notice!;
        showFailureSnackBar(context, notice);
      },
      builder: (context, state) {
        final colors = context.appColors;
        return Scaffold(
          appBar: AppBar(
            leading: const AppBackButton(),
            title: Text('${context.l10n.repairTitle} ${job.jobNo}'),
            actions: const [SettingsMenuButton()],
          ),
          body: SafeArea(
            child: switch (state) {
              RepairDraftLoading() => const Center(
                child: CircularProgressIndicator.adaptive(),
              ),
              RepairDraftFailure(:final failure) => Center(
                child: Text(
                  context.messageForFailure(failure),
                  style: TextStyle(color: colors.textRegular, fontSize: 14),
                ),
              ),
              RepairDraftReady(:final draft) => _Body(draft: draft, job: job),
            },
          ),
        );
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.draft, required this.job});

  final RepairDraft draft;
  final Job job;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Insets.lg),
            children: [
              _SectionTitle(context.l10n.repairHardwareList),
              for (final hw in draft.hardwares)
                DraftHardwareCard(
                  hardware: hw,
                  onTap: () =>
                      context.push('/job/${job.jobId}/repair/hw/${hw.localId}'),
                ),
              const SizedBox(height: Insets.xs),
              _AddHardwareTile(job: job),
              const SizedBox(height: Insets.lg),
              _SectionTitle(context.l10n.repairFees),
              if (draft.fees.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Insets.xs),
                  child: Text(
                    '—',
                    style: TextStyle(color: colors.textSecondary, fontSize: 13),
                  ),
                )
              else
                Wrap(
                  spacing: Insets.xs,
                  runSpacing: Insets.xs,
                  children: [for (final f in draft.fees) _FeeChip(fee: f)],
                ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, ControlSize.buttonMd),
                  padding: const EdgeInsets.symmetric(horizontal: Insets.xs),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _showFeeDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: Text(context.l10n.repairAddFee),
              ),
              const SizedBox(height: Insets.lg),
              _SectionTitle(context.l10n.repairDeliveryNoteNo),
              TextFormField(
                initialValue: draft.deliveryNoteNo,
                decoration: InputDecoration(
                  hintText: context.l10n.repairDeliveryNoteNo,
                  isDense: true,
                ),
                onChanged: (v) => context.read<RepairDraftBloc>().add(
                  RepairDeliveryNoteChanged(v),
                ),
              ),
            ],
          ),
        ),
        BottomActionBar(
          child: FilledButton(
            onPressed: draft.readyForPreview
                ? () => context.push(
                    '/job/${job.jobId}/repair/preview',
                    extra: job,
                  )
                : null,
            child: Text(context.l10n.repairSave),
          ),
        ),
      ],
    );
  }

  Future<void> _showFeeDialog(BuildContext context) async {
    final bloc = context.read<RepairDraftBloc>();
    var category = FeeCategory.transport;
    final amountCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(dialogContext.l10n.repairAddFee),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<FeeCategory>(
                value: category,
                isExpanded: true,
                items: [
                  for (final c in FeeCategory.values)
                    DropdownMenuItem(
                      value: c,
                      child: Text(feeCategoryLabel(dialogContext, c)),
                    ),
                ],
                onChanged: (c) => setState(() => category = c!),
              ),
              const SizedBox(height: Insets.sm),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: dialogContext.l10n.repairFeeAmount,
                  prefixText: r'$',
                  isDense: true,
                ),
              ),
            ],
          ),
          actionsPadding: EdgeInsets.zero,
          actions: const [ConfirmDialogActions()],
        ),
      ),
    );
    if (confirmed ?? false) {
      final amount = double.tryParse(amountCtrl.text) ?? 0;
      bloc.add(RepairFeeAdded(category: category, amount: amount));
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.xs),
      child: Text(
        text,
        style: TextStyle(
          color: context.appColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// PRD P12：虚线红框「+ 加入另一件硬件」卡片。
class _AddHardwareTile extends StatelessWidget {
  const _AddHardwareTile({required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return DashedBorderCard(
      borderColor: colors.danger,
      onTap: () => context.push('/job/${job.jobId}/repair/add', extra: job),
      child: Text(
        context.l10n.repairAddHardware,
        style: TextStyle(color: colors.danger, fontSize: 14),
      ),
    );
  }
}

class _FeeChip extends StatelessWidget {
  const _FeeChip({required this.fee});

  final SpecialFee fee;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final amount = NumberFormat('#,##0').format(fee.amount);
    return InputChip(
      // shrinkWrap+compact：去掉 M3 默认触控垫高，否则行距被芯片盒撑开
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      labelPadding: const EdgeInsets.symmetric(horizontal: Insets.xs),
      label: Text(
        '${feeCategoryLabel(context, fee.category)} \$$amount',
        style: TextStyle(color: colors.textRegular, fontSize: 13),
      ),
      onDeleted: () =>
          context.read<RepairDraftBloc>().add(RepairFeeRemoved(fee.feeId)),
    );
  }
}
