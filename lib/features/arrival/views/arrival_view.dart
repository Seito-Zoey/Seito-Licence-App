import 'package:flutter/foundation.dart';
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
import '../domain/entities/device_position.dart';
import '../domain/repositories/position_source.dart';
import '../../../shared/widgets/header_actions.dart';
import '../../../shared/widgets/app_back_button.dart';

/// P06 到場確認：地图 + 围栏状态条 + 「確認到達/取消到達」。
/// 按钮可用性由 GeofenceCubit 决定（≤100m 且精度 ≤50m）。
class ArrivalView extends StatelessWidget {
  const ArrivalView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ArrivalBloc, ArrivalState>(
      listenWhen: (p, c) => c is ArrivalFailure,
      listener: (context, state) {
        if (state is ArrivalFailure) {
          showFailureSnackBar(context, state.failure);
        }
      },
      builder: (context, arrival) {
        final job = arrival.job;
        return Scaffold(
          appBar: AppBar(
            leading: const AppBackButton(),
            title: Text(context.l10n.arrivalTitle),
            actions: const [HeaderActions()],
          ),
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
          padding: const EdgeInsets.all(Insets.xl),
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
        return ShopMapView(
          region: job.region,
          shopLat: job.shopLat!,
          shopLng: job.shopLng!,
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
    if (job.shopLat == null) return const SizedBox.shrink();

    return BlocBuilder<GeofenceCubit, GeofenceState>(
      builder: (context, geo) {
        final arrived = job.myStatus == JobStatus.onSite;
        final located = geo is GeofenceLocated ? geo : null;
        // TODO(location): debug 包跳过围栏限制，便于模拟器联调；release 保持原逻辑
        final canConfirm =
            !arrived &&
            arrival is ArrivalReady &&
            (kDebugMode || (located != null && located.withinFence));

        return Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StatusLine(geo: geo, arrived: arrived),
              const SizedBox(height: Insets.md),
              if (arrived) ...[
                FilledButton(
                  onPressed: () =>
                      context.push('/job/${job.jobId}/shop', extra: job),
                  child: Text(context.l10n.arrivalEnterShop),
                ),
                const SizedBox(height: Insets.sm),
                OutlinedButton(
                  onPressed: arrival is ArrivalSubmitting
                      ? null
                      : () => context.read<ArrivalBloc>().add(
                          const ArrivalCancelRequested(),
                        ),
                  child: Text(context.l10n.arrivalCancelArrive),
                ),
              ] else
                FilledButton(
                  onPressed: canConfirm
                      ? () => _confirmArrival(context, located)
                      : null,
                  child: arrival is ArrivalSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator.adaptive(
                            strokeWidth: 2,
                          ),
                        )
                      : Text(context.l10n.arrivalConfirm),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmArrival(
    BuildContext context,
    GeofenceLocated? located,
  ) async {
    final bloc = context.read<ArrivalBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.arrivalConfirm),
        content: Text(
          dialogContext.l10n.arrivalDialogMessage(
            located?.distanceM.round() ?? 0,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.btnCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.l10n.arrivalConfirm),
          ),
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
            _line(
              colors.textRegular,
              context.l10n.arrivalDistance(distanceM.round()),
            ),
            if (lowAccuracy) ...[
              const SizedBox(height: Insets.xs),
              _line(colors.warning, context.l10n.arrivalLowAccuracy),
            ] else if (!withinFence) ...[
              const SizedBox(height: Insets.xs),
              _line(colors.danger, context.l10n.arrivalOutOfFence),
            ],
          ],
        ),
    };
  }

  Widget _line(Color color, String text) =>
      Text(text, style: TextStyle(color: color, fontSize: 14));
}
