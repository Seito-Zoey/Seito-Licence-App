import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/account_actions.dart';
import '../../../shared/widgets/header_actions.dart';
import '../domain/entities/job.dart';
import '../domain/entities/job_stats.dart';
import '../widgets/job_card.dart';
import '../widgets/stat_pill.dart';

/// P04 今日 Call 列表：标题（日期）+ 统计胶囊 + 同步 + 卡片列表。
/// 纯展示，不知道 Bloc。
class TodayJobsView extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final localeName = Localizations.localeOf(context).toString();
    final date = DateFormat(
      'yyyy年MM月dd日(EEE)',
      localeName,
    ).format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.appName),
        actions: const [
          HeaderActions(),
          Padding(
            padding: EdgeInsets.only(right: Insets.sm),
            child: AccountActions(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (pendingUploads > 0)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: Insets.lg,
                  vertical: Insets.sm,
                ),
                color: colors.warningSurface,
                child: Text(
                  context.l10n.listPendingSync(pendingUploads),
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
                  const SizedBox(height: Insets.sm),
                  // PRD：更新時間 + 同步鍵固定在標題右下角
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        context.l10n.listUpdatedAt(
                          DateFormat('HH:mm').format(syncedAt),
                        ),
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: Insets.sm),
                      OutlinedButton.icon(
                        onPressed: isSyncing ? null : onSync,
                        icon: const Icon(Icons.sync, size: 16),
                        label: Text(context.l10n.btnSync),
                      ),
                    ],
                  ),
                  const SizedBox(height: Insets.sm),
                  Row(
                    children: [
                      StatPill(
                        label: context.l10n.listPendingCount(stats.pending),
                        color: colors.warning,
                      ),
                      const SizedBox(width: Insets.sm),
                      StatPill(
                        label: context.l10n.listCompletedCount(stats.completed),
                        color: colors.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: Insets.lg),
                  if (jobs.isEmpty)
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
                    for (final job in jobs) ...[
                      JobCard(job: job, onTap: () => onJobTap(job)),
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
}
