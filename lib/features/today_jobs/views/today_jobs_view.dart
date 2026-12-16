import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/account_actions.dart';
import '../../../shared/widgets/confirm_dialog_actions.dart';
import '../domain/entities/job.dart';
import '../domain/entities/job_stats.dart';
import '../domain/entities/job_status.dart';
import '../widgets/job_card.dart';
import '../widgets/stat_pill.dart';

/// P04 今日 Call 列表：标题（日期）+ 更新时间 + 统计胶囊（可筛选）+ 同步 + 卡片列表。
/// 胶囊点击筛选列表（再点恢复全部），筛选是本地 UI 态。
class TodayJobsView extends StatefulWidget {
  const TodayJobsView({
    super.key,
    required this.jobs,
    required this.stats,
    required this.syncedAt,
    required this.isSyncing,
    required this.pendingUploads,
    required this.onSync,
    required this.onJobTap,
  });

  final List<Job> jobs;
  final JobStats stats;
  final DateTime syncedAt;
  final bool isSyncing;
  final int pendingUploads;
  final VoidCallback onSync;
  final ValueChanged<Job> onJobTap;

  @override
  State<TodayJobsView> createState() => _TodayJobsViewState();
}

enum _ListFilter { all, pending, completed }

class _TodayJobsViewState extends State<TodayJobsView> {
  _ListFilter _filter = _ListFilter.all;

  bool _visible(Job job) => switch (_filter) {
    _ListFilter.all => true,
    _ListFilter.completed => job.myStatus == JobStatus.completed,
    _ListFilter.pending => job.myStatus != JobStatus.completed,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final localeName = Localizations.localeOf(context).toString();
    final date = DateFormat(
      context.l10n.todayJobsDateFmt,
      localeName,
    ).format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.appName),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: Insets.sm),
            child: AccountActions(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.pendingUploads > 0)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: Insets.lg,
                  vertical: Insets.sm,
                ),
                color: colors.warningSurface,
                child: Text(
                  context.l10n.listPendingSync(widget.pendingUploads),
                  style: TextStyle(color: colors.warning, fontSize: 12),
                ),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(Insets.lg),
                children: [
                  Center(
                    child: Text(
                      context.l10n.listTitle(date),
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  // const SizedBox(height: Insets.sm),
                  // PRD：更新時間 + 同步小圖標固定在標題右下角
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        context.l10n.listUpdatedAt(
                          DateFormat(
                            'yyyy-MM-dd HH:mm:ss',
                          ).format(widget.syncedAt),
                        ),
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      widget.isSyncing
                          ? const Padding(
                              padding: EdgeInsets.all(4),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : IconButton(
                              onPressed: () => _confirmSync(context),
                              icon: Icon(
                                Icons.sync,
                                size: 20,
                                color: colors.primary,
                              ),
                              tooltip: context.l10n.btnSync,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.all(4),
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                            ),
                    ],
                  ),
                  // const SizedBox(height: Insets.sm),
                  // 统计胶囊（点击筛选）+ 右侧 md 同步键
                  Row(
                    children: [
                      StatPill(
                        label: context.l10n.listPendingCount(
                          widget.stats.pending,
                        ),
                        color: colors.warning,
                        selected: _filter == _ListFilter.pending,
                        onTap: () => setState(
                          () => _filter = _filter == _ListFilter.pending
                              ? _ListFilter.all
                              : _ListFilter.pending,
                        ),
                      ),
                      const SizedBox(width: Insets.sm),
                      StatPill(
                        label: context.l10n.listCompletedCount(
                          widget.stats.completed,
                        ),
                        color: colors.success,
                        selected: _filter == _ListFilter.completed,
                        onTap: () => setState(
                          () => _filter = _filter == _ListFilter.completed
                              ? _ListFilter.all
                              : _ListFilter.completed,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Insets.lg),
                  if (widget.jobs.where(_visible).isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: Insets.xxl),
                      child: Center(
                        child: Text(
                          context.l10n.listEmpty,
                          style: TextStyle(color: colors.textSecondary),
                        ),
                      ),
                    )
                  else
                    for (final job in widget.jobs.where(_visible)) ...[
                      JobCard(job: job, onTap: () => widget.onJobTap(job)),
                      const SizedBox(height: Insets.md),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 同步小圖標點擊後先確認，再觸發 onSync。
  Future<void> _confirmSync(BuildContext context) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        content: Text(l10n.listSyncConfirm),
        actionsPadding: EdgeInsets.zero,
        actions: const [ConfirmDialogActions()],
      ),
    );
    if (ok == true) widget.onSync();
  }
}
