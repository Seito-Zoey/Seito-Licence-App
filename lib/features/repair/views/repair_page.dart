import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../shared/l10n/failure_l10n.dart';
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
import '../../../shared/widgets/header_actions.dart';
import '../../../shared/widgets/app_back_button.dart';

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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.messageForFailure(notice))),
        );
      },
      builder: (context, state) {
        final colors = context.appColors;
        return Scaffold(
          appBar: AppBar(
            leading: const AppBackButton(),
            title: Text('${context.l10n.repairTitle} 路 ${job.jobNo}'),
            actions: const [HeaderActions()],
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
              _AddHardwareTile(jobId: job.jobId),
              const SizedBox(height: Insets.lg),
              _SectionTitle(context.l10n.repairFees),
              if (draft.fees.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Insets.sm),
                  child: Text(
                    '—',
                    style: TextStyle(color: colors.textSecondary, fontSize: 13),
                  ),
                )
              else
                Wrap(
                  spacing: Insets.sm,
                  runSpacing: Insets.xs,
                  children: [for (final f in draft.fees) _FeeChip(fee: f)],
                ),
              const SizedBox(height: Insets.sm),
              TextButton.icon(
                onPressed: () => _showFeeDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: Text(context.l10n.repairAddFee),
              ),
              const SizedBox(height: Insets.lg),
              _SectionTitle(context.l10n.repairSignee),
              TextFormField(
                initialValue: draft.signeeName,
                decoration: InputDecoration(
                  hintText: context.l10n.repairSignee,
                  isDense: true,
                ),
                onChanged: (v) => context.read<RepairDraftBloc>().add(
                  RepairSigneeChanged(name: v),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: FilledButton(
            onPressed: draft.readyForPreview
                ? () => context.push(
                    '/job/${job.jobId}/repair/preview',
                    extra: job,
                  )
                : null,
            child: Text(context.l10n.repairNext),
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
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(dialogContext.l10n.btnCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(dialogContext.l10n.btnConfirm),
            ),
          ],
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
      padding: const EdgeInsets.only(bottom: Insets.sm),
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

class _AddHardwareTile extends StatelessWidget {
  const _AddHardwareTile({required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.md),
      onTap: () => context.push('/job/$jobId/repair/add'),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          border: Border.all(color: colors.textSecondary),
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        child: Center(
          child: Text(
            context.l10n.repairAddHardware,
            style: TextStyle(color: colors.info, fontSize: 14),
          ),
        ),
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
      label: Text(
        '${feeCategoryLabel(context, fee.category)} \$$amount',
        style: TextStyle(color: colors.textRegular, fontSize: 13),
      ),
      onDeleted: () =>
          context.read<RepairDraftBloc>().add(RepairFeeRemoved(fee.feeId)),
    );
  }
}
