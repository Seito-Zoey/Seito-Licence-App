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
/// 右上 建單負責人；右中 分類徽章；右下 距離。
class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    this.onTap,
    this.distanceMeters,
  });

  final Job job;
  final VoidCallback? onTap;

  /// 距离覆盖：服务端 JobDetail 不带距离字段时，由外层用本地定位算好传入。
  final int? distanceMeters;

  String _distance(BuildContext context) {
    final m = distanceMeters ?? job.distanceMeters;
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

  /// 分类图标兜底：状态色对色弱用户不可分辨，徽章里带一个小图标。
  IconData _categoryIcon() => switch (job.category) {
    JobCategory.urgent => Icons.priority_high,
    JobCategory.bookedToday => Icons.event_available,
    JobCategory.noMa => Icons.block,
    JobCategory.bookedFuture => Icons.schedule,
    JobCategory.normal => Icons.handyman_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final completed = job.myStatus == JobStatus.completed;
    // PRD 3.6：已完成工單整卡轉綠，不再保留分類色。
    final style = completed
        ? (accent: colors.success, surface: colors.successSurface)
        : jobCategoryStyle(colors, job.category);
    final removed = job.myStatus == JobStatus.removedByServer;
    final expected = job.expectedArriveAt;
    final expectedText = expected == null
        ? ''
        : DateFormat('d/M/yyyy HH:mm').format(expected);
    // 有预订时间且已过点、工单还未走完 → 逾期，expected 行转红提示
    final overdue =
        expected != null &&
        expected.isBefore(DateTime.now()) &&
        !completed &&
        !removed;
    final distance = _distance(context);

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
                      ],
                    ),
                  ),
                  const SizedBox(width: Insets.xs),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        job.createStaff ?? '—',
                        style: TextStyle(
                          color: colors.textRegular,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: Insets.sm),
                      _CategoryBadge(
                        label: _categoryLabel(context),
                        color: style.accent,
                        icon: _categoryIcon(),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: Insets.xs),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.jobCreatedAt(
                        DateFormat('HH:mm').format(job.createdAt),
                      ),
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  // 即将到预订提醒：bookingStartInMin 仅预订前 1–60 分钟下发，
                  // 与「已逾期」互斥（一未来一过去）；已完成/已移除不再提醒
                  if (job.bookingStartInMin != null &&
                      !completed &&
                      !removed) ...[
                    _StatusTag(
                      label: context.l10n.jobBookingIn(job.bookingStartInMin!),
                      color: colors.warning,
                      icon: Icons.schedule,
                    ),
                    const SizedBox(width: Insets.sm),
                  ],
                  // 逾期 tag 与「前往中/已完成」同一行同一位置
                  if (expected != null && overdue) ...[
                    _StatusTag(
                      label: context.l10n.jobOverdue,
                      color: colors.danger,
                      icon: Icons.warning_amber_rounded,
                    ),
                    const SizedBox(width: Insets.sm),
                  ],
                  if (removed)
                    _StatusTag(
                      label: context.l10n.jobRemoved,
                      color: colors.textSecondary,
                      icon: Icons.delete_outline,
                    )
                  else if (job.myStatus == JobStatus.enRoute)
                    _StatusTag(
                      label: context.l10n.jobEnRoute,
                      color: colors.info,
                      icon: Icons.directions_run,
                    )
                  else if (completed)
                    _StatusTag(
                      label: context.l10n.jobCompleted,
                      color: colors.success,
                      icon: Icons.check_circle,
                    ),
                ],
              ),
              const SizedBox(height: Insets.xs),
              Row(
                children: [
                  Expanded(
                    // 无预订时间：裸标签灰字（同建立时间）；有值：统一绿
                    // （同预订绿卡边框色）；逾期一律转红
                    child: Text(
                      '${context.l10n.jobExpectedArrive} $expectedText'
                          .trimRight(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: overdue
                            ? colors.danger
                            : expected == null
                            ? colors.textSecondary
                            : colors.success,
                        fontSize: 13,
                        fontWeight: overdue ? FontWeight.w500 : FontWeight.w400,
                      ),
                    ),
                  ),
                  // 距离是扫视首要目标：导航图标 + 加粗加大
                  if (distance.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      // 项目约定：图标与文字同行一律垂直居中（字形中线对齐）
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.near_me,
                          size: 13,
                          color: colors.textPrimary,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          distance,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 13,
                            height: 1.0,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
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
  const _CategoryBadge({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        // 图标 13 / 文字 11 字号不同，显式声明垂直居中对齐
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 2),
          Text(
            label,
            // height:1 收紧文字行高框——否则行框比图标高，
            // Row 居中的是盒子不是字形，视觉上图标居上
            style: TextStyle(
              color: color,
              fontSize: 11,
              height: 1.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      // 图标与文字同行一律垂直居中（字形中线对齐）
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: Insets.xs),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            height: 1.0,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
