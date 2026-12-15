import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../today_jobs/domain/entities/job_status.dart';
import '../bloc/job_detail_bloc.dart';
import '../bloc/job_detail_event.dart';
import '../bloc/job_detail_state.dart';
import '../../../shared/widgets/header_actions.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/failure_snack_bar.dart';

/// P05 工單詳情：READ ONLY 字段 + 「我現在過去/取消前往」。
/// 确认与 1h 预订冲突弹窗由 BlocListener 按状态触发（副作用不进 Widget 树）。
class JobDetailView extends StatelessWidget {
  const JobDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<JobDetailBloc, JobDetailState>(
      listenWhen: (p, c) => c is JobDetailConfirming || c is JobDetailFailure,
      listener: (context, state) {
        switch (state) {
          case JobDetailConfirming(:final conflicts):
            _showDepartDialog(context, conflicts);
          case JobDetailFailure(:final failure):
            showFailureSnackBar(context, failure);
          default:
            break;
        }
      },
      builder: (context, state) {
        final job = state.job;
        final busy = state is JobDetailChecking || state is JobDetailSubmitting;
        return Scaffold(
          appBar: AppBar(
            leading: const AppBackButton(),
            title: Text(job.jobNo),
            actions: const [HeaderActions()],
          ),
          body: SafeArea(
            child: Column(
              children: [
                const _ReadOnlyTag(),
                Expanded(child: _FieldList(job: job)),
                _DepartBar(job: job, busy: busy),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showDepartDialog(
    BuildContext context,
    List<Job> conflicts,
  ) async {
    final bloc = context.read<JobDetailBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => conflicts.isEmpty
          ? _ConfirmDialog()
          : _ConflictDialog(conflicts: conflicts),
    );
    bloc.add(
      confirmed ?? false
          ? const JobDetailDepartConfirmed()
          : const JobDetailDepartDismissed(),
    );
  }
}

class _ConfirmDialog extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.detailGoConfirmTitle),
      content: Text(context.l10n.detailGoConfirmMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.l10n.btnCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(context.l10n.detailGoConfirm),
        ),
      ],
    );
  }
}

/// PRD 冲突提示格式：`[工單號碼] [店舖名稱] - [預訂時間]`。
class _ConflictDialog extends StatelessWidget {
  const _ConflictDialog({required this.conflicts});

  final List<Job> conflicts;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AlertDialog(
      title: Text(context.l10n.detailConflictTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.detailConflictMessage),
          const SizedBox(height: Insets.sm),
          for (final j in conflicts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Insets.xs),
              child: Text(
                '${j.jobNo} ${j.shopName} - '
                '${DateFormat('HH:mm').format(j.expectedArriveAt!)}',
                style: TextStyle(color: colors.textRegular, fontSize: 13),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.l10n.btnCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(context.l10n.detailGoConfirm),
        ),
      ],
    );
  }
}

class _ReadOnlyTag extends StatelessWidget {
  const _ReadOnlyTag();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.all(Insets.lg),
        padding: const EdgeInsets.symmetric(
          horizontal: Insets.sm,
          vertical: Insets.xs,
        ),
        decoration: BoxDecoration(
          color: colors.infoSurface,
          borderRadius: BorderRadius.circular(Radii.sm),
        ),
        child: Text(
          context.l10n.detailReadOnly,
          style: TextStyle(
            color: colors.info,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _FieldList extends StatelessWidget {
  const _FieldList({required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final rows = <(String, String)>[
      (context.l10n.detailFieldClientName, job.clientName ?? '—'),
      (context.l10n.detailFieldShopName, job.shopName),
      (context.l10n.detailFieldAddress, job.shopAddress ?? '—'),
      (
        context.l10n.detailFieldContact,
        '${job.contactName ?? '—'} / ${job.contactTel ?? '—'}',
      ),
      (
        context.l10n.detailFieldOrderTime,
        DateFormat('yyyy-MM-dd HH:mm').format(job.createdAt),
      ),
      (context.l10n.detailFieldProblem, job.problem),
      (context.l10n.detailFieldWarranty, job.warrantyType ?? '—'),
      (context.l10n.detailFieldRepairNote, job.repairNote ?? '—'),
      (context.l10n.detailFieldServiceTime, job.serviceTime ?? '—'),
    ];

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) => Padding(
        padding: const EdgeInsets.symmetric(vertical: Insets.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              rows[i].$1,
              style: TextStyle(color: colors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: Insets.xs),
            Text(
              rows[i].$2,
              style: TextStyle(color: colors.textPrimary, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

/// 底部动作条：
/// - pending →「我現在過去」（主）+「到場確認」直達（狀態機允許跳過前往）
/// - enRoute →「到場確認」（主，进 P06 地图页）+「取消前往」（次）
/// - onSite 以后交由 P06+ 流程页面，此处不再显示。
class _DepartBar extends StatelessWidget {
  const _DepartBar({required this.job, required this.busy});

  final Job job;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    void goArrival() => context.push('/job/${job.jobId}/arrive', extra: job);
    final bloc = context.read<JobDetailBloc>();

    void goShop() => context.push('/job/${job.jobId}/shop', extra: job);
    final buttons = switch (job.myStatus) {
      JobStatus.pending => [
        FilledButton(
          onPressed: busy
              ? null
              : () => bloc.add(const JobDetailDepartRequested()),
          child: Text(context.l10n.detailGoNow),
        ),
        TextButton(
          onPressed: busy ? null : goArrival,
          child: Text(context.l10n.arrivalTitle),
        ),
      ],
      JobStatus.enRoute => [
        FilledButton(
          onPressed: busy ? null : goArrival,
          child: Text(context.l10n.arrivalTitle),
        ),
        OutlinedButton(
          onPressed: busy
              ? null
              : () => bloc.add(const JobDetailDepartCancelRequested()),
          child: Text(context.l10n.detailCancelDepart),
        ),
      ],
      JobStatus.onSite => [
        FilledButton(
          onPressed: goShop,
          child: Text(context.l10n.arrivalEnterShop),
        ),
      ],
      _ => const <Widget>[],
    };
    if (buttons.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(Insets.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (busy)
            const Padding(
              padding: EdgeInsets.only(bottom: Insets.sm),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                ),
              ),
            ),
          for (var i = 0; i < buttons.length; i++) ...[
            if (i > 0) const SizedBox(height: Insets.sm),
            buttons[i],
          ],
        ],
      ),
    );
  }
}
