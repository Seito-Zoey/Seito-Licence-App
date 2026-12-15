import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../theme/app_palette.dart';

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
