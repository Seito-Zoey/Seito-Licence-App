import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/format/date_time_format.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../today_jobs/domain/entities/job_status.dart';
import '../bloc/job_detail_bloc.dart';
import '../bloc/job_detail_event.dart';
import '../bloc/job_detail_state.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../../../shared/widgets/bottom_action_bar.dart';
import '../../../shared/widgets/confirm_dialog_actions.dart';
import '../../../shared/widgets/active_jobs_dialog.dart';
import '../../../shared/widgets/failure_snack_bar.dart';

/// P05 工單詳情：READ ONLY 字段 + 「我現在過去/取消前往」。
/// 确认与 1h 预订冲突弹窗由 BlocListener 按状态触发（副作用不进 Widget 树）。
class JobDetailView extends StatelessWidget {
  const JobDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<JobDetailBloc, JobDetailState>(
      listenWhen: (p, c) =>
          c is JobDetailConfirming ||
          c is JobDetailBlocked ||
          c is JobDetailFailure ||
          c is JobDetailRemoved,
      listener: (context, state) {
        switch (state) {
          case JobDetailRemoved(:final reason):
            _showRemovedDialog(context, state.job, reason);
          case JobDetailConfirming(:final conflicts, :final forArrival):
            // 「到場確認」入口无冲突时不弹窗，直接进 P06（PRD 3.4 无此确认弹窗）
            if (forArrival && conflicts.isEmpty) {
              context.read<JobDetailBloc>().add(
                const JobDetailDepartDismissed(),
              );
              context.push('/job/${state.job.jobId}/arrive', extra: state.job);
            } else {
              _showDepartDialog(context, state.job, conflicts, forArrival);
            }
          case JobDetailBlocked(:final activeJobs):
            _showActiveJobsDialog(context, activeJobs);
          case JobDetailFailure(:final failure):
            showFailureSnackBar(context, failure);
          default:
            break;
        }
      },
      builder: (context, state) {
        final colors = context.appColors;
        final job = state.job;
        final busy = state is JobDetailChecking || state is JobDetailSubmitting;
        return Scaffold(
          appBar: CommonAppBar(title: context.l10n.jobDetailTitle),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(Insets.lg),
                  child: Row(
                    children: [
                      const _ReadOnlyTag(),
                      const Spacer(),
                      Text(
                        job.jobNo,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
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
    Job job,
    List<Job> conflicts,
    bool forArrival,
  ) async {
    final bloc = context.read<JobDetailBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => conflicts.isEmpty
          ? const _ConfirmDialog()
          : _ConflictDialog(conflicts: conflicts),
    );
    if (forArrival) {
      // 「到場確認」入口：确认不触发 depart，复位 Confirming 后导航 P06
      bloc.add(const JobDetailDepartDismissed());
      if ((confirmed ?? false) && context.mounted) {
        context.push('/job/${job.jobId}/arrive', extra: job);
      }
      return;
    }
    bloc.add(
      confirmed ?? false
          ? const JobDetailDepartConfirmed()
          : const JobDetailDepartDismissed(),
    );
  }

  Future<void> _showActiveJobsDialog(
    BuildContext context,
    List<Job> activeJobs,
  ) async {
    final bloc = context.read<JobDetailBloc>();
    final goToActive = await ActiveJobsDialog.show(context, activeJobs);
    if (!context.mounted) return;
    bloc.add(const JobDetailDepartDismissed());
    if (goToActive) {
      context.push('/job/${activeJobs.first.jobId}', extra: activeJobs.first);
    }
  }

  /// 工单被删/被转派：阻断式提示（只能确认），确认后 go('/') 清栈回列表。
  /// go 而非 pop——上方可能压着 P06/店铺页或另一个详情，全链都已失效。
  Future<void> _showRemovedDialog(
    BuildContext context,
    Job job,
    JobDetailRemovedReason reason,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        content: Text(
          switch (reason) {
            JobDetailRemovedReason.deleted =>
              dialogContext.l10n.jobEventCancelled(job.jobNo),
            JobDetailRemovedReason.reassigned =>
              dialogContext.l10n.jobEventReassigned(job.jobNo),
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.l10n.btnConfirm),
          ),
        ],
      ),
    );
    if (context.mounted) context.go('/');
  }
}

class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.detailGoConfirmTitle),
      content: Text(context.l10n.detailGoConfirmMessage),
      actionsPadding: EdgeInsets.zero,
      actions: [
        ConfirmDialogActions(confirmLabel: context.l10n.detailGoConfirm),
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
                '${fmtDateTime(j.expectedArriveAt)}',
                style: TextStyle(color: colors.textRegular, fontSize: 13),
              ),
            ),
        ],
      ),
      actionsPadding: EdgeInsets.zero,
      actions: [
        // PRD 3.3：冲突警告窗的确认钮统一为「確定前往」，不分入口
        ConfirmDialogActions(confirmLabel: context.l10n.detailGoConfirm),
      ],
    );
  }
}

class _ReadOnlyTag extends StatelessWidget {
  const _ReadOnlyTag();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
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
    );
  }
}

class _FieldList extends StatelessWidget {
  const _FieldList({required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final locale = Localizations.localeOf(context);
    final rows = <(String, String)>[
      (context.l10n.detailFieldClientName, job.clientName ?? '—'),
      (context.l10n.detailFieldShopName, job.shopName),
      (
        context.l10n.detailFieldAddress,
        job.shopAddressFor(
              locale.languageCode,
              countryCode: locale.countryCode,
              scriptCode: locale.scriptCode,
            ) ??
            '—',
      ),
      (
        context.l10n.detailFieldContact,
        '${job.contactName ?? '—'} / ${job.contactTel ?? '—'}',
      ),
      (
        context.l10n.detailFieldOrderTime,
        fmtDateTime(job.createdAt),
      ),
      (context.l10n.detailFieldProblem, job.problem),
      (context.l10n.detailFieldWarranty, job.warrantyType ?? '—'),
      (context.l10n.detailFieldRepairNote, job.repairNote ?? '—'),
      (context.l10n.detailFieldServiceTime, fmtDateTimeRaw(job.serviceTime)),
    ];

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) => Padding(
        padding: const EdgeInsets.symmetric(vertical: Insets.md),
        // label 固定 84 + 内容同行右侧；内容多行时 label 对齐首行
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 84,
              child: Text(
                rows[i].$1,
                style: TextStyle(color: colors.textSecondary, fontSize: 13),
              ),
            ),
            Expanded(
              child: Text(
                rows[i].$2,
                style: TextStyle(color: colors.textPrimary, fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 底部动作条（PRD 3.3/3.4：「我現在過去」非強制——pending 也可直达到场）：
/// - pending →「我現在過去」（主，确认弹窗）→ enRoute；「到場確認」（次，进 P06）。
/// - enRoute →「到場確認」（主，进 P06 地图页）+「取消前往」（次）
/// - onSite →「進入店舖」（主）+「取消到場」（次，回退 enRoute，释放在途占用）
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
        OutlinedButton(
          onPressed: busy
              ? null
              : () => bloc.add(const JobDetailGoArrivalRequested()),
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
        OutlinedButton(
          onPressed: busy
              ? null
              : () => bloc.add(const JobDetailArriveCancelRequested()),
          child: Text(context.l10n.arrivalCancelArrive),
        ),
      ],
      _ => const <Widget>[],
    };
    if (buttons.isEmpty) return const SizedBox.shrink();

    return BottomActionBar(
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
