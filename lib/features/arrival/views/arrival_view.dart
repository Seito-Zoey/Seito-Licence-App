import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/failure_snack_bar.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/map/shop_map_view.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../today_jobs/domain/entities/job_status.dart';
import '../bloc/arrival_bloc.dart';
import '../bloc/arrival_event.dart';
import '../bloc/arrival_state.dart';
import '../bloc/geofence_cubit.dart';
import '../bloc/geofence_state.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../../../shared/widgets/active_jobs_dialog.dart';
import '../../../shared/widgets/confirm_dialog_actions.dart';
import '../domain/entities/device_position.dart';
import '../domain/repositories/position_source.dart';

/// P06 到場確認（PRD 3.4）：地图 Pin + 定位点（无围栏圆圈）、
/// 距离/警告状态条、底部「我已到場」——100m 外停用；
/// 到场后按钮变灰，再次點擊可取消到場狀態。
/// 按钮可用性由 GeofenceCubit 决定（≤100m 且精度 ≤50m）。
class ArrivalView extends StatelessWidget {
  const ArrivalView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ArrivalBloc, ArrivalState>(
      listenWhen: (p, c) => c is ArrivalFailure || c is ArrivalBlocked,
      listener: (context, state) {
        switch (state) {
          case ArrivalFailure(:final failure):
            showFailureSnackBar(context, failure);
          case ArrivalBlocked(:final activeJobs):
            _showActiveJobsDialog(context, activeJobs);
          default:
            break;
        }
      },
      builder: (context, arrival) {
        final job = arrival.job;
        return Scaffold(
          appBar: CommonAppBar(title: context.l10n.arrivalTitle),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(child: _MapArea(job: job)),
                _FencePanel(job: job, arrival: arrival),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showActiveJobsDialog(
    BuildContext context,
    List<Job> activeJobs,
  ) async {
    final bloc = context.read<ArrivalBloc>();
    final goToActive = await ActiveJobsDialog.show(context, activeJobs);
    if (!context.mounted) return;
    bloc.add(const ArrivalBlockedDismissed());
    if (goToActive) {
      context.push('/job/${activeJobs.first.jobId}', extra: activeJobs.first);
    }
  }
}

class _MapArea extends StatelessWidget {
  const _MapArea({required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (job.shopLat == null || job.shopLng == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Text(
            context.l10n.arrivalNoShopLocation,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.textRegular, fontSize: 15),
          ),
        ),
      );
    }
    return BlocBuilder<GeofenceCubit, GeofenceState>(
      builder: (context, geo) {
        final located = geo is GeofenceLocated ? geo : null;
        final locale = Localizations.localeOf(context);
        return ShopMapView(
          region: job.region,
          shopLat: job.shopLat!,
          shopLng: job.shopLng!,
          shopName: job.shopName,
          shopAddress: job.shopAddressFor(
            locale.languageCode,
            countryCode: locale.countryCode,
            scriptCode: locale.scriptCode,
          ),
          userLat: located?.position.lat,
          userLng: located?.position.lng,
        );
      },
    );
  }
}

class _FencePanel extends StatelessWidget {
  const _FencePanel({required this.job, required this.arrival});

  final Job job;
  final ArrivalState arrival;

  @override
  Widget build(BuildContext context) {
    // 门店无坐标（门店无地址/geocode 失败）：降级为免距离校验模式——
    // 不挂 GeofenceCubit，「我已到場」常驻可用，确认时现取定位
    if (job.shopLat == null || job.shopLng == null) {
      return _buildNoFence(context);
    }

    return BlocBuilder<GeofenceCubit, GeofenceState>(
      builder: (context, geo) {
        final arrived = job.myStatus == JobStatus.onSite;
        final located = geo is GeofenceLocated ? geo : null;
        // Checking（一人一单预检）与 Submitting 都算 busy：禁用 + spinner
        final busy =
            arrival is ArrivalChecking || arrival is ArrivalSubmitting;
        // ArrivalFailure 也可重试（失败 SnackBar 后按钮不能变死）
        final canConfirm =
            !arrived &&
            (arrival is ArrivalReady || arrival is ArrivalFailure) &&
            located != null &&
            located.withinFence;

        return Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StatusLine(geo: geo, arrived: arrived),
              const SizedBox(height: Insets.md),
              if (arrived) ...[
                // 到场后主操作是进店铺；取消到場为弱化次操作，
                // 弹确认窗防误触（已到场状态由 _StatusLine 展示）
                FilledButton(
                  // pushReplacement：到店页使命已完成，整页销毁——
                  // 地图 platform view / GeofenceCubit 定位轮询一并停掉，
                  // 进店后不再空耗渲染与定位；要回到场页从工单详情重进
                  onPressed: () => context.pushReplacement(
                    '/job/${job.jobId}/shop',
                    extra: job,
                  ),
                  child: Text(context.l10n.arrivalEnterShop),
                ),
                const SizedBox(height: Insets.sm),
                OutlinedButton(
                  onPressed: busy ? null : () => _cancelArrival(context),
                  child: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator.adaptive(
                            strokeWidth: 2,
                          ),
                        )
                      : Text(context.l10n.arrivalCancelArrive),
                ),
              ] else
                // PRD 3.4：100 米范围外按钮为灰色停用状态，
                // 弹确认窗防误触（已到场状态由 _StatusLine 展示）
                FilledButton(
                  onPressed:
                      busy || !canConfirm
                          ? null
                          : () => _confirmArrival(context, located),
                  child: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator.adaptive(
                            strokeWidth: 2,
                          ),
                        )
                      : Text(context.l10n.arrivalImHere),
                ),
            ],
          ),
        );
      },
    );
  }

  /// 无门店坐标的降级面板：无地图/无距离判定，提示文案 + 常驻确认按钮。
  /// 到场后操作与围栏模式一致（進入店舖 / 取消到場）。
  Widget _buildNoFence(BuildContext context) {
    final arrived = job.myStatus == JobStatus.onSite;
    final busy = arrival is ArrivalChecking || arrival is ArrivalSubmitting;
    return Padding(
      padding: const EdgeInsets.all(Insets.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (arrived) ...[
            FilledButton(
              onPressed: () => context.pushReplacement(
                '/job/${job.jobId}/shop',
                extra: job,
              ),
              child: Text(context.l10n.arrivalEnterShop),
            ),
            const SizedBox(height: Insets.sm),
            OutlinedButton(
              onPressed: busy ? null : () => _cancelArrival(context),
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                    )
                  : Text(context.l10n.arrivalCancelArrive),
            ),
          ] else
            FilledButton(
              onPressed:
                  busy ||
                      (arrival is! ArrivalReady &&
                          arrival is! ArrivalFailure)
                  ? null
                  : () => _confirmArrivalNoFence(context),
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                    )
                  : Text(context.l10n.arrivalImHere),
            ),
        ],
      ),
    );
  }

  /// 免距离校验确认：到场位置由 Bloc 在 Checking 态里现取
  /// （lastKnown → current() 5s 封顶），取不到也照常到场——
  /// 服务端 lat/lng 可选、只记录不校验，不在按钮前死等定位。
  Future<void> _confirmArrivalNoFence(BuildContext context) async {
    final bloc = context.read<ArrivalBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.arrivalTitle),
        content: Text(dialogContext.l10n.arrivalDialogMessageNoCoords),
        actionsPadding: EdgeInsets.zero,
        actions: [
          ConfirmDialogActions(confirmLabel: dialogContext.l10n.arrivalConfirm),
        ],
      ),
    );
    if (confirmed ?? false) {
      bloc.add(const ArrivalConfirmRequested(null));
    }
  }

  Future<void> _confirmArrival(
    BuildContext context,
    GeofenceLocated? located,
  ) async {
    final bloc = context.read<ArrivalBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.arrivalTitle),
        content: Text(
          dialogContext.l10n.arrivalDialogMessage(
            located?.distanceM.round() ?? 0,
          ),
        ),
        actionsPadding: EdgeInsets.zero,
        actions: [
          ConfirmDialogActions(confirmLabel: dialogContext.l10n.arrivalConfirm),
        ],
      ),
    );
    if (confirmed ?? false) {
      // debug 且没有定位时，用店铺坐标兜底，保证请求仍带 lat/lng
      final position = located?.position ??
          DevicePosition(
            lat: job.shopLat ?? 0,
            lng: job.shopLng ?? 0,
            accuracyM: 0,
          );
      bloc.add(ArrivalConfirmRequested(position));
    }
  }

  /// 「取消到場」确认弹窗：取消是低频破坏性操作，二次确认防误触。
  Future<void> _cancelArrival(BuildContext context) async {
    final bloc = context.read<ArrivalBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.arrivalCancelArrive),
        content: Text(dialogContext.l10n.arrivalCancelArriveMessage),
        actionsPadding: EdgeInsets.zero,
        actions: [
          ConfirmDialogActions(
            confirmLabel: dialogContext.l10n.arrivalCancelArrive,
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      bloc.add(const ArrivalCancelRequested());
    }
  }
}

/// 围栏状态行：定位中 / 精度不足 / 無法定位 / 距離提示 + 100m 外標籤。
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.geo, required this.arrived});

  final GeofenceState geo;
  final bool arrived;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (arrived) {
      return _line(colors.success, context.l10n.arrivalArrived);
    }
    return switch (geo) {
      GeofenceLocating() => _line(
        colors.textSecondary,
        context.l10n.arrivalLocating,
      ),
      GeofenceUnavailable(:final reason) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _line(colors.danger, context.l10n.arrivalGpsDenied),
          if (reason == 'deniedForever' || reason == 'serviceDisabled') ...[
            const SizedBox(height: Insets.sm),
            TextButton(
              onPressed: () {
                final source = context.read<PositionSource>();
                if (reason == 'serviceDisabled') {
                  source.openLocationSettings();
                } else {
                  source.openAppSettings();
                }
              },
              child: Text(context.l10n.arrivalOpenSettings),
            ),
          ],
        ],
      ),
      GeofenceLocated(
        :final distanceM,
        :final withinFence,
        :final lowAccuracy,
      ) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 距离做成 chip（同原型）：底色胶囊，比裸文字更醒目
            _chip(
              colors,
              context.l10n.arrivalDistance(distanceM.round()),
            ),
            if (lowAccuracy) ...[
              const SizedBox(height: Insets.xs),
              _line(colors.warning, context.l10n.arrivalLowAccuracy),
            ] else if (withinFence) ...[
              const SizedBox(height: Insets.xs),
              _line(colors.success, context.l10n.arrivalWithinFence),
            ] else ...[
              const SizedBox(height: Insets.xs),
              _line(colors.danger, context.l10n.arrivalOutOfFence),
            ],
          ],
        ),
    };
  }

  Widget _line(Color color, String text) =>
      Text(text, style: TextStyle(color: color, fontSize: 14));

  Widget _chip(AppThemeColors colors, String text) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: Insets.sm,
      vertical: Insets.xs,
    ),
    decoration: BoxDecoration(
      color: colors.infoSurface,
      borderRadius: BorderRadius.circular(Radii.pill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.near_me, size: 14, color: colors.info),
        const SizedBox(width: Insets.xs),
        Text(
          text,
          style: TextStyle(
            color: colors.info,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
