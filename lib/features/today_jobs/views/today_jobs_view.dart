import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../shared/geo/geo_utils.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/confirm_dialog_actions.dart';
import '../../arrival/bloc/device_position_cubit.dart';
import '../../arrival/domain/entities/device_position.dart';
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
    required this.onRefresh,
    required this.onJobTap,
  });

  final List<Job> jobs;
  final JobStats stats;
  final DateTime syncedAt;
  final bool isSyncing;
  final int pendingUploads;
  final VoidCallback onSync;

  /// 下拉刷新：由页面注入，Future 结束时指示器收起
  final Future<void> Function() onRefresh;
  final ValueChanged<Job> onJobTap;

  @override
  State<TodayJobsView> createState() => _TodayJobsViewState();
}

enum _ListFilter { all, pending, completed }

class _TodayJobsViewState extends State<TodayJobsView> {
  _ListFilter _filter = _ListFilter.all;

  /// 本次 isSyncing 是否由按钮触发——下拉刷新也走同一 sync 事件，
  /// 但那时 RefreshIndicator 已提供进度，按钮不应再转（双重反馈）
  bool _syncFromButton = false;

  @override
  void didUpdateWidget(TodayJobsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isSyncing && !widget.isSyncing) _syncFromButton = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 常驻粗粒度定位由 DevicePositionCubit 托管（幂等启动）；
    // lastKnown 先出值，之后移动 ≥50m 自动刷新卡片距离
    context.read<DevicePositionCubit>().ensureStarted();
  }

  int? _distanceFor(Job job, DevicePosition? pos) {
    // 有实时定位优先现算——payload 里的 distanceMeters 是拉单时的服务端快照
    final lat = job.shopLat;
    final lng = job.shopLng;
    if (pos != null && lat != null && lng != null) {
      // 坐标未过 /location 校验（载荷可能是 GCJ-02，错 ~600m）：先留空，
      // 等仓库回写 verified 坐标后一次出真值，避免错值闪动
      if (!job.shopCoordsVerified && job.shopCode != null) return null;
      return GeoUtils.haversineMeters(pos.lat, pos.lng, lat, lng).round();
    }
    return job.distanceMeters;
  }

  bool _visible(Job job) => switch (_filter) {
    _ListFilter.all => true,
    _ListFilter.completed => job.myStatus == JobStatus.completed,
    _ListFilter.pending => job.myStatus != JobStatus.completed,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final devicePos = context.watch<DevicePositionCubit>().state;
    final localeName = Localizations.localeOf(context).toString();
    final date = DateFormat(
      context.l10n.todayJobsDateFmt,
      localeName,
    ).format(DateTime.now());

    // Scaffold/AppBar 由页面层提供：加载失败/加载中态也要保住头部栏
    return Column(
      children: [
        if (widget.pendingUploads > 0)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.lg,
              vertical: Insets.md,
            ),
            color: colors.warningSurface,
            child: Text(
              context.l10n.listPendingSync(widget.pendingUploads),
              style: TextStyle(color: colors.warning, fontSize: 12),
            ),
          ),
        // 固定头部：标题 + 更新时间/同步键——抬出 ListView，
        // 列表下拉/滚动时这一组不动（PRD"固定"）
        Padding(
          padding: const EdgeInsets.only(
            left: Insets.lg,
            right: Insets.lg,
            top: Insets.md,
          ),
          child: Column(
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
              const SizedBox(height: Insets.xs),
              // PRD：更新時間 + 同步小圖標固定在標題右下側；
              // 时间在前、同步在后（trailing action 惯例）
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    context.l10n.listUpdatedAt(
                      DateFormat('yyyy-MM-dd HH:mm:ss').format(widget.syncedAt),
                    ),
                    style: TextStyle(color: colors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(width: Insets.xs),
                  // 同步键：浅蓝圆角方底（infoSurface）衬 primary 图标；
                  // syncing 时同底换 spinner，视觉占位不变
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: colors.infoSurface,
                      borderRadius: BorderRadius.circular(Radii.sm),
                    ),
                    child: widget.isSyncing && _syncFromButton
                        ? const Center(
                            child: SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton(
                            onPressed: () => _confirmSync(context),
                            icon: Icon(
                              Icons.sync,
                              size: 16,
                              color: colors.primary,
                            ),
                            tooltip: context.l10n.btnSync,
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              // 人员可能已移动，下拉顺带强制取一次新 fix
              unawaited(context.read<DevicePositionCubit>().refresh());
              await widget.onRefresh();
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(Insets.lg),
              children: [
                // 统计胶囊（点击筛选）+ 右侧 md 同步键
                Row(
                  children: [
                    Expanded(
                      child: StatPill(
                        label: context.l10n.listPendingCount(
                          widget.stats.pending,
                        ),
                        color: colors.warning,
                        surfaceColor: colors.warningSurface,
                        selected: _filter == _ListFilter.pending,
                        onTap: () => setState(
                          () => _filter = _filter == _ListFilter.pending
                              ? _ListFilter.all
                              : _ListFilter.pending,
                        ),
                      ),
                    ),
                    const SizedBox(width: Insets.sm),
                    Expanded(
                      child: StatPill(
                        label: context.l10n.listCompletedCount(
                          widget.stats.completed,
                        ),
                        color: colors.success,
                        surfaceColor: colors.successSurface,
                        selected: _filter == _ListFilter.completed,
                        onTap: () => setState(
                          () => _filter = _filter == _ListFilter.completed
                              ? _ListFilter.all
                              : _ListFilter.completed,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Insets.md),
                if (widget.jobs.where(_visible).isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: Insets.xxl),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 48,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(height: Insets.sm),
                          Text(
                            context.l10n.listEmpty,
                            style: TextStyle(color: colors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final job in widget.jobs.where(_visible)) ...[
                    JobCard(
                      job: job,
                      distanceMeters: _distanceFor(job, devicePos),
                      onTap: () => widget.onJobTap(job),
                    ),
                    const SizedBox(height: Insets.md),
                  ],
              ],
            ),
          ),
        ),
      ],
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
    if (ok == true) {
      setState(() => _syncFromButton = true);
      widget.onSync();
    }
  }
}
