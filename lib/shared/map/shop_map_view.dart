import 'package:flutter/material.dart';

import '../../features/today_jobs/domain/entities/job.dart' show ShopRegion;
import '../geo/geo_utils.dart';
import '../theme/app_theme_colors.dart';
import 'google_shop_map.dart';

/// 地图通道抽象（docs/01 §双地图）：按门店 region 选底图 SDK。
/// - hk/mo/未指明 → Google Maps（WGS-84 直接使用）
/// - mainland → 高德（GCJ-02，坐标需 wgs84ToGcj02 转换）——SDK 待接入
///
/// 调用方只面对本组件，换通道不改上层。
class ShopMapView extends StatelessWidget {
  const ShopMapView({
    super.key,
    required this.region,
    required this.shopLat,
    required this.shopLng,
    this.userLat,
    this.userLng,
    this.fenceRadiusM = 100,
  });

  final ShopRegion? region;
  final double shopLat;
  final double shopLng;
  final double? userLat;
  final double? userLng;
  final double fenceRadiusM;

  @override
  Widget build(BuildContext context) {
    if (region == ShopRegion.mainland) {
      // 门店/用户坐标都需转到 GCJ-02 再交给高德底图。
      final (sLat, sLng) = GeoUtils.wgs84ToGcj02(shopLat, shopLng);
      final user = (userLat != null && userLng != null)
          ? GeoUtils.wgs84ToGcj02(userLat!, userLng!)
          : null;
      return _AmapShopMap(
        shopLat: sLat,
        shopLng: sLng,
        userLat: user?.$1,
        userLng: user?.$2,
        fenceRadiusM: fenceRadiusM,
      );
    }
    return GoogleShopMap(
      shopLat: shopLat,
      shopLng: shopLng,
      userLat: userLat,
      userLng: userLng,
      fenceRadiusM: fenceRadiusM,
    );
  }
}

/// TODO(map): 接入 amap_flutter_map（需内地合规配置：隐私协议 + key）。
/// 暂用占位容器，区域为 mainland 时不阻塞开发。
class _AmapShopMap extends StatelessWidget {
  const _AmapShopMap({
    required this.shopLat,
    required this.shopLng,
    this.userLat,
    this.userLng,
    required this.fenceRadiusM,
  });

  final double shopLat;
  final double shopLng;
  final double? userLat;
  final double? userLng;
  final double fenceRadiusM;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ColoredBox(
      color: colors.infoSurface,
      child: Center(
        child: Text(
          'AMap (GCJ-02)\n'
          '${shopLat.toStringAsFixed(5)}, ${shopLng.toStringAsFixed(5)}',
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.textSecondary, fontSize: 13),
        ),
      ),
    );
  }
}
