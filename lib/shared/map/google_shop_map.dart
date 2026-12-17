import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../shared/l10n/l10n_x.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme_colors.dart';

/// 通过 `--dart-define=GOOGLE_MAPS_API_KEY=...` 注入；未配置时不初始化 SDK。
/// iOS 还需要在 AppDelegate 里 `GMSServices.provideAPIKey(...)`，否则 Map SDK 会崩。
const String _mapsApiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');

/// 地图总开关：原生 key 已配置好（iOS 在 Info.plist、Android 在 manifest）时置 true；
/// 也可以直接传 GOOGLE_MAPS_API_KEY。两者都为空则渲染占位，不初始化 SDK。
bool get _mapsEnabled =>
    const bool.fromEnvironment('MAPS_ENABLED', defaultValue: false) ||
    _mapsApiKey.isNotEmpty;

/// Google Maps 通道（港澳，WGS-84 直接使用）。
/// 店舖 Pin + 藍色围栏圈 + 用户当前位置点。
class GoogleShopMap extends StatelessWidget {
  const GoogleShopMap({
    super.key,
    required this.shopLat,
    required this.shopLng,
    this.userLat,
    this.userLng,
    this.fenceRadiusM = 100,
  });

  final double shopLat;
  final double shopLng;
  final double? userLat;
  final double? userLng;
  final double fenceRadiusM;

  @override
  Widget build(BuildContext context) {
    // 未配置 key（或平台不支持）时降级为占位，避免 iOS 上 Google Maps SDK 崩溃
    if (!_mapsEnabled) {
      return const _MapUnavailable();
    }

    final shop = LatLng(shopLat, shopLng);
    return GoogleMap(
      initialCameraPosition: CameraPosition(target: shop, zoom: 17),
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      markers: {
        Marker(markerId: const MarkerId('shop'), position: shop),
        if (userLat != null && userLng != null)
          Marker(
            markerId: const MarkerId('me'),
            position: LatLng(userLat!, userLng!),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueAzure,
            ),
          ),
      },
      circles: {
        Circle(
          circleId: const CircleId('fence'),
          center: shop,
          radius: fenceRadiusM,
          strokeWidth: 2,
          strokeColor: AppPalette.blue600,
          fillColor: AppPalette.blue600.withValues(alpha: 0.2),
        ),
      },
    );
  }
}


/// 地图不可用时的占位：到场确认/围栏判定不依赖地图渲染。
class _MapUnavailable extends StatelessWidget {
  const _MapUnavailable();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.map_outlined, color: colors.textSecondary),
            const SizedBox(height: 8),
            Text(
              context.l10n.mapUnavailable,
              style: TextStyle(color: colors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
