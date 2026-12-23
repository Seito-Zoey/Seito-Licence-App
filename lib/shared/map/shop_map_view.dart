import 'dart:math';
import 'dart:typed_data';

import 'package:amap_flutter_base/amap_flutter_base.dart';
import 'package:amap_flutter_map/amap_flutter_map.dart';
import 'package:flutter/material.dart';

import '../../features/arrival/data/amap_privacy.dart';
import '../../features/today_jobs/domain/entities/job.dart' show ShopRegion;
import '../geo/geo_utils.dart';
import '../l10n/l10n_x.dart';
import '../theme/app_theme_colors.dart';
import 'google_shop_map.dart';
import 'marker_icons.dart';

/// 高德 Android Key 与定位通道共用同一 dart-define（一把 Key 同时服务
/// 定位 + 3D 地图 SDK）。
const String _amapKey = String.fromEnvironment('AMAP_ANDROID_KEY');

/// 地图通道抽象（docs/01 §双地图）：按门店 region 选底图 SDK。
/// - mainland → 高德（GCJ-02，坐标需 wgs84ToGcj02 转换）
/// - hk/mo/未指明 → Google Maps（WGS-84 直接使用）
/// - 兜底：Google 通道不可用（未配 key / 无 GMS 的 POS 终端渲染不了）
///   → 自动切高德（港澳同样有瓦片）
///
/// 调用方只面对本组件，换通道不改上层。
class ShopMapView extends StatelessWidget {
  const ShopMapView({
    super.key,
    required this.region,
    required this.shopLat,
    required this.shopLng,
    this.shopName,
    this.shopAddress,
    this.userLat,
    this.userLng,
  });

  final ShopRegion? region;
  final double shopLat;
  final double shopLng;
  final String? shopName;
  final String? shopAddress;
  final double? userLat;
  final double? userLng;

  @override
  Widget build(BuildContext context) {
    final useAmap = region == ShopRegion.mainland || !googleMapsEnabled;
    if (useAmap) {
      // 门店/用户坐标都需转到 GCJ-02 再交给高德底图。
      final (sLat, sLng) = GeoUtils.wgs84ToGcj02(shopLat, shopLng);
      final user = (userLat != null && userLng != null)
          ? GeoUtils.wgs84ToGcj02(userLat!, userLng!)
          : null;
      return _AmapShopMap(
        shopLat: sLat,
        shopLng: sLng,
        shopName: shopName,
        shopAddress: shopAddress,
        userLat: user?.$1,
        userLng: user?.$2,
      );
    }
    return GoogleShopMap(
      shopLat: shopLat,
      shopLng: shopLng,
      shopName: shopName,
      shopAddress: shopAddress,
      userLat: userLat,
      userLng: userLng,
    );
  }
}

/// 高德底图（GCJ-02）：店铺 Pin + 工程师蓝点（PRD 3.4，无围栏圆圈）。
/// 工程师位置已知时相机自动缩放到同时框住两个点（bounds + padding）。
/// 合规硬门槛：未授权隐私同意 / 未配 key 时不得初始化地图 SDK → 占位。
class _AmapShopMap extends StatefulWidget {
  const _AmapShopMap({
    required this.shopLat,
    required this.shopLng,
    this.shopName,
    this.shopAddress,
    this.userLat,
    this.userLng,
  });

  final double shopLat;
  final double shopLng;
  final String? shopName;
  final String? shopAddress;
  final double? userLat;
  final double? userLng;

  @override
  State<_AmapShopMap> createState() => _AmapShopMapState();
}

class _AmapShopMapState extends State<_AmapShopMap> {
  static const double _fitPadding = 48;

  AMapController? _controller;
  bool _fitted = false;
  Uint8List? _shopIcon;
  Uint8List? _meIcon;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dpr = MediaQuery.devicePixelRatioOf(context);
    MapMarkerIcons.shop(dpr).then((b) {
      if (mounted) setState(() => _shopIcon = b);
    });
    MapMarkerIcons.engineer(dpr).then((b) {
      if (mounted) setState(() => _meIcon = b);
    });
  }

  @override
  void didUpdateWidget(_AmapShopMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 定位晚于地图创建时才到达：补一次 bounds 拟合（只做一次，不跟用户手势抢相机）
    if (!_fitted) _fitBounds();
  }

  void _fitBounds() {
    final controller = _controller;
    final userLat = widget.userLat;
    final userLng = widget.userLng;
    if (controller == null || userLat == null || userLng == null) return;
    _fitted = true;
    controller.moveCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(
            min(widget.shopLat, userLat),
            min(widget.shopLng, userLng),
          ),
          northeast: LatLng(
            max(widget.shopLat, userLat),
            max(widget.shopLng, userLng),
          ),
        ),
        _fitPadding,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!AmapPrivacy.agreed || _amapKey.isEmpty) {
      return const _AmapMapUnavailable();
    }
    final shop = LatLng(widget.shopLat, widget.shopLng);
    return AMapWidget(
      apiKey: const AMapApiKey(androidKey: _amapKey),
      privacyStatement: const AMapPrivacyStatement(
        hasContains: true,
        hasShow: true,
        hasAgree: true,
      ),
      initialCameraPosition: CameraPosition(target: shop, zoom: 17),
      onMapCreated: (controller) {
        _controller = controller;
        _fitBounds();
      },
      compassEnabled: true,
      markers: {
        Marker(
          position: shop,
          icon: _shopIcon != null
              ? BitmapDescriptor.fromBytes(_shopIcon!)
              : BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
            title: widget.shopName ?? context.l10n.mapMarkerShop,
            snippet: widget.shopAddress,
          ),
        ),
        if (widget.userLat != null && widget.userLng != null)
          Marker(
            position: LatLng(widget.userLat!, widget.userLng!),
            icon: _meIcon != null
                ? BitmapDescriptor.fromBytes(_meIcon!)
                : BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure,
                  ),
            infoWindow: InfoWindow(title: context.l10n.mapMarkerMe),
          ),
      },
    );
  }
}

class _AmapMapUnavailable extends StatelessWidget {
  const _AmapMapUnavailable();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.divider),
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
