import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../domain/entities/job.dart';
import '../domain/entities/job_category.dart';
import '../domain/entities/job_status.dart';
import 'job_category_style.dart';

/// 今日 Call 工单卡片（PRD P04）：
/// 左上 工單編號/店舖/問題/建立時間；左下 Expected arrive；
/// 右上 員工姓名；右中 分類徽章；右下 距離。
class JobCard extends StatelessWidget {
  const JobCard({super.key, required this.job, this.onTap});

  final Job job;
  final VoidCallback? onTap;

  String _distance(BuildContext context) {
    final m = job.distanceMeters;
    if (m == null) return '';
    if (m < 1000) {
      return context.l10n.jobDistanceM(m);
    }
    final km = (m / 1000).toStringAsFixed(1);
    return context.l10n.jobDistanceKm(km);
  }

  String _categoryLabel(BuildContext context) => switch (job.category) {
    JobCategory.urgent => context.l10n.jobCatUrgent,
    JobCategory.bookedToday => context.l10n.jobCatBookedToday,
    JobCategory.noMa => context.l10n.jobCatNoMa,
    JobCategory.bookedFuture => context.l10n.jobCatBookedFuture,
    JobCategory.normal => context.l10n.jobCatNormal,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final style = jobCategoryStyle(colors, job.category);
    final removed = job.myStatus == JobStatus.removedByServer;
    final expected = job.expectedArriveAt;
    final expectedText = expected == null
        ? ''
        : DateFormat('d/M/yyyy HH:mm').format(expected);

    return Opacity(
      opacity: removed ? 0.5 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: removed ? null : onTap,
        child: Container(
          padding: const EdgeInsets.all(Insets.md),
          decoration: BoxDecoration(
            color: style.surface,
            border: Border.all(color: style.accent, width: 1.2),
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.jobNo,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: Insets.xs),
                        Text(
                          job.shopName,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: Insets.xs),
                        Text(
                          job.problem,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.textRegular,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: Insets.xs),
                        Text(
                          context.l10n.jobCreatedAt(
                            DateFormat('HH:mm').format(job.createdAt),
                          ),
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Insets.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        job.assigneeName,
                        style: TextStyle(
                          color: colors.textRegular,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: Insets.sm),
                      _CategoryBadge(
                        label: _categoryLabel(context),
                        color: style.accent,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: Insets.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${context.l10n.jobExpectedArrive} $expectedText'
                          .trimRight(),
                      style: TextStyle(color: colors.textRegular, fontSize: 13),
                    ),
                  ),
                  if (job.myStatus == JobStatus.enRoute)
                    _StatusTag(
                      label: context.l10n.jobEnRoute,
                      color: colors.info,
                    )
                  else if (job.myStatus == JobStatus.completed)
                    _StatusTag(
                      label: context.l10n.jobCompleted,
                      color: colors.success,
                    ),
                  Text(
                    _distance(context),
                    style: TextStyle(
                      color: colors.textRegular,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Insets.sm,
        vertical: Insets.xs,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: Insets.sm),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.directions_run, size: 14, color: color),
          const SizedBox(width: Insets.xs),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
