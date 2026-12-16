import 'package:flutter/material.dart';

import 'package:intl/intl.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../domain/entities/job.dart';
import '../domain/entities/job_category.dart';
import '../domain/entities/job_stats.dart';
import '../widgets/job_card.dart';
// import '../widgets/job_category_style.dart';
import '../widgets/stat_pill.dart';

/// P04 今日 Call 列表：标题（日期）+ 统计胶囊 + 同步 + 卡片列表。
/// 纯展示，不知道 Bloc。
class TodayJobsView extends StatefulWidget {
  const TodayJobsView({
    super.key,
    required this.jobs,
    required this.stats,
    required this.syncedAt,
    required this.isSyncing,
    required this.pendingUploads,
    required this.onSync,
    required this.onRefresh,
    required this.onJobTap,
  });

  final List<Job> jobs;
  final JobStats stats;
  final DateTime syncedAt;
  final bool isSyncing;
  final int pendingUploads;
  final VoidCallback onSync;

  /// 下拉刷新：由页面注入，完成时 Future 结束（RefreshIndicator 依赖）
  final Future<void> Function() onRefresh;
  final ValueChanged<Job> onJobTap;

  @override
  State<TodayJobsView> createState() => _TodayJobsViewState();
}

class _TodayJobsViewState extends State<TodayJobsView> {
  /// null = 全部；否则只看该分类
  JobCategory? _filter;

  //   String _categoryLabel(BuildContext context, JobCategory category) =>
  //       switch (category) {
  //         JobCategory.urgent => context.l10n.jobCatUrgent,
  //         JobCategory.bookedToday => context.l10n.jobCatBookedToday,
  //         JobCategory.noMa => context.l10n.jobCatNoMa,
  //         JobCategory.bookedFuture => context.l10n.jobCatBookedFuture,
  //         JobCategory.normal => context.l10n.jobCatNormal,
  //       };
  //
  //
  @override
  Widget build(BuildContext context) {
    final jobs = widget.jobs;
    final stats = widget.stats;
    final syncedAt = widget.syncedAt;
    final isSyncing = widget.isSyncing;
    final pendingUploads = widget.pendingUploads;
    final onSync = widget.onSync;
    final onRefresh = widget.onRefresh;
    final onJobTap = widget.onJobTap;
    final visibleJobs = _filter == null
        ? jobs
        : jobs.where((job) => job.category == _filter).toList(growable: false);
    final colors = context.appColors;
    final localeName = Localizations.localeOf(context).toString();
    final date = DateFormat(
      'yyyy年MM月dd日(EEE)',
      localeName,
    ).format(DateTime.now());

    return SafeArea(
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
            child: RefreshIndicator(
              onRefresh: onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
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
                  const SizedBox(height: Insets.sm),
                  //                   Wrap(
                  //                     spacing: Insets.sm,
                  //                     runSpacing: Insets.sm,
                  //                     children: [
                  //                       _CategoryChip(
                  //                         label: '${context.l10n.listFilterAll} ${jobs.length}',
                  //                         accent: colors.primary,
                  //                         surface: colors.surface,
                  //                         selected: _filter == null,
                  //                         onTap: () => setState(() => _filter = null),
                  //                       ),
                  //                       for (final category in JobCategory.values)
                  //                         _CategoryChip(
                  //                           label:
                  //                               '${_categoryLabel(context, category)} '
                  //                               '${jobs.where((job) => job.category == category).length}',
                  //                           accent: jobCategoryStyle(colors, category).accent,
                  //                           surface: jobCategoryStyle(colors, category).surface,
                  //                           selected: _filter == category,
                  //                           onTap: () => setState(() => _filter = category),
                  //                         ),
                  //                     ],
                  //                   ),
                  //
                  const SizedBox(height: Insets.lg),
                  if (visibleJobs.isEmpty)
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
                    for (final job in visibleJobs) ...[
                      JobCard(job: job, onTap: () => onJobTap(job)),
                      const SizedBox(height: Insets.md),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// /// 分类筛选胶囊：边框/底色取自 [jobCategoryStyle]，与工单卡片 5 色一致。
// class _CategoryChip extends StatelessWidget {
//   const _CategoryChip({
//     required this.label,
//     required this.accent,
//     required this.surface,
//     required this.selected,
//     required this.onTap,
//   });
//
//   final String label;
//   final Color accent;
//   final Color surface;
//   final bool selected;
//   final VoidCallback onTap;
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         padding: const EdgeInsets.symmetric(
//           horizontal: Insets.md,
//           vertical: Insets.sm,
//         ),
//         decoration: BoxDecoration(
//           // 边框宽度固定 1px、字重固定：选中只靠底色，避免布局跳动
//           color: selected ? surface : null,
//           border: Border.all(color: accent),
//           borderRadius: BorderRadius.circular(999),
//         ),
//         child: Text(
//           label,
//           style: TextStyle(
//             color: accent,
//             fontSize: 12,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//       ),
//     );
//   }
// }
//
