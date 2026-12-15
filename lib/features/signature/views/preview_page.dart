import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../repair/bloc/repair_draft_bloc.dart';
import '../../repair/bloc/repair_draft_state.dart';
import '../../repair/domain/entities/draft_hardware.dart';
import '../../repair/domain/entities/repair_draft.dart';
import '../../repair/widgets/repair_labels.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../../shared/widgets/header_actions.dart';
import '../../../shared/widgets/app_back_button.dart';

/// P20 臨時維修單預覽：整单 READ ONLY 渲染
/// （硬件/相片/問題/零件/費用/簽署人），確認後「前往簽署」。
class PreviewPage extends StatelessWidget {
  const PreviewPage({super.key, required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.signPreviewTitle),
        actions: const [HeaderActions()],
      ),
      body: SafeArea(
        child: BlocBuilder<RepairDraftBloc, RepairDraftState>(
          builder: (context, state) {
            final draft = switch (state) {
              RepairDraftReady(:final draft) => draft,
              _ => null,
            };
            if (draft == null) {
              return const Center(child: CircularProgressIndicator.adaptive());
            }
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(Insets.lg),
                    children: [
                      Text(
                        context.l10n.signPreviewReadonly,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: Insets.sm),
                      _JobHeader(job: job, draft: draft),
                      const SizedBox(height: Insets.lg),
                      _SectionLabel(
                        context.l10n.signPreviewHardwareCount(
                          '${draft.hardwares.length}',
                        ),
                      ),
                      for (final hw in draft.hardwares) _HwRow(hw: hw),
                      if (draft.fees.isNotEmpty) ...[
                        const SizedBox(height: Insets.lg),
                        _SectionLabel(context.l10n.signPreviewFees),
                        _FeesBlock(draft: draft),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(Insets.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.pop(),
                          child: Text(context.l10n.signPreviewBack),
                        ),
                      ),
                      const SizedBox(width: Insets.sm),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => context.push(
                            '/job/${job.jobId}/repair/sign',
                            extra: job,
                          ),
                          child: Text(context.l10n.signPreviewNext),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _JobHeader extends StatelessWidget {
  const _JobHeader({required this.job, required this.draft});

  final Job job;
  final RepairDraft draft;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final df = DateFormat('yyyy-MM-dd HH:mm');
    final client = job.clientName;
    final clientShop =
        client == null || client.isEmpty ? job.shopName : '$client · ${job.shopName}';
    Widget row(String label, String value) => Padding(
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.md),
        child: Column(
          children: [
            row(job.jobNo, clientShop),
            row(context.l10n.detailFieldProblem, job.problem),
            if (draft.startedAt != null)
              row(
                context.l10n.detailFieldServiceTime,
                df.format(draft.startedAt!),
              ),
            if (draft.signeeName != null && draft.signeeName!.isNotEmpty)
              row(
                context.l10n.signName,
                '${draft.signeeName}'
                '${draft.signeeRole != null ? ' / ${draft.signeeRole}' : ''}',
              ),
          ],
        ),
      ),
    );
  }
}

class _HwRow extends StatelessWidget {
  const _HwRow({required this.hw});

  final DraftHardware hw;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final photoCount = hw.photos.values.fold<int>(0, (n, l) => n + l.length);
    final thumb = hw.photos.values.expand((l) => l).firstOrNull?.localPath;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: Padding(
        padding: const EdgeInsets.all(Insets.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (thumb != null)
                  Padding(
                    padding: const EdgeInsets.only(right: Insets.sm),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(Radii.sm),
                      child: Image.file(
                        File(thumb),
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hw.name,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'SN: ${hw.sn} · ${hw.modelNo}',
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  context.l10n.signPreviewPhotos('$photoCount'),
                  style: TextStyle(color: colors.textSecondary, fontSize: 12),
                ),
              ],
            ),
            if (hw.problem != null && hw.problem!.isNotEmpty)
              _line(context.l10n.shopRecordFieldProblem, hw.problem!),
            if (hw.solution != null && hw.solution!.isNotEmpty)
              _line(context.l10n.shopRecordFieldSolution, hw.solution!),
            if (hw.parts.isNotEmpty)
              _line(
                context.l10n.repairPartsSelected,
                hw.parts.map((p) => '${p.partNo} x${p.qty}').join(', '),
              ),
          ],
        ),
      ),
    );
  }

  Widget _line(String label, String value) {
    return Builder(
      builder: (context) {
        final colors = context.appColors;
        return Padding(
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
                  value,
                  style: TextStyle(color: colors.textRegular, fontSize: 13),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FeesBlock extends StatelessWidget {
  const _FeesBlock({required this.draft});

  final RepairDraft draft;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final total = draft.fees.fold<double>(0, (s, f) => s + f.amount);
    final fmt = NumberFormat('#,##0');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.md),
        child: Column(
          children: [
            for (final f in draft.fees)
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
                      '\$${fmt.format(f.amount)}',
                      style: TextStyle(color: colors.textPrimary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            const Divider(height: Insets.lg),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.signPreviewFeeTotal(fmt.format(total)),
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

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
