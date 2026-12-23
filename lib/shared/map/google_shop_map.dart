import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../shared/l10n/l10n_x.dart';
import '../theme/app_theme_colors.dart';
import 'marker_icons.dart';

/// 通过 `--dart-define=GOOGLE_MAPS_API_KEY=...` 注入；未配置时不初始化 SDK。
/// iOS 还需要在 AppDelegate 里 `GMSServices.provideAPIKey(...)`，否则 Map SDK 会崩。
const String _mapsApiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');

/// 地图总开关：原生 key 已配置好（iOS 在 Info.plist、Android 在 manifest）时置 true；
/// 也可以直接传 GOOGLE_MAPS_API_KEY。两者都为空则渲染占位，不初始化 SDK。
/// 公开给 ShopMapView 做通道兜底判定（无 key → 港澳门店也走高德通道）。
bool get googleMapsEnabled =>
    const bool.fromEnvironment('MAPS_ENABLED', defaultValue: false) ||
    _mapsApiKey.isNotEmpty;

/// Google Maps 通道（港澳，WGS-84 直接使用）。
/// 店舖 Pin + 用户当前位置点（PRD 3.4：不画围栏范围圆圈）。
/// 工程师位置已知时相机自动缩放到同时框住两个点（bounds + padding）。
class GoogleShopMap extends StatefulWidget {
  const GoogleShopMap({
    super.key,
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
  State<GoogleShopMap> createState() => _GoogleShopMapState();
}

class _GoogleShopMapState extends State<GoogleShopMap> {
  static const double _fitPadding = 48;

  GoogleMapController? _controller;
  bool _fitted = false;
  double _dpr = 3;
  Uint8List? _shopIcon;
  Uint8List? _meIcon;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dpr = MediaQuery.devicePixelRatioOf(context);
    MapMarkerIcons.shop(_dpr).then((b) {
      if (mounted) setState(() => _shopIcon = b);
    });
    MapMarkerIcons.engineer(_dpr).then((b) {
      if (mounted) setState(() => _meIcon = b);
    });
  }

  @override
  void didUpdateWidget(GoogleShopMap oldWidget) {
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
    controller.animateCamera(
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
    // 未配置 key（或平台不支持）时降级为占位，避免 iOS 上 Google Maps SDK 崩溃
    if (!googleMapsEnabled) {
      return const _MapUnavailable();
    }

    final shop = LatLng(widget.shopLat, widget.shopLng);
    return GoogleMap(
      initialCameraPosition: CameraPosition(target: shop, zoom: 17),
      onMapCreated: (controller) {
        _controller = controller;
        _fitBounds();
      },
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      markers: {
        Marker(
          markerId: const MarkerId('shop'),
          position: shop,
          icon: _shopIcon != null
              ? BitmapDescriptor.bytes(_shopIcon!, imagePixelRatio: _dpr)
              : BitmapDescriptor.defaultMarker,
          infoWindow: InfoWindow(
            title: widget.shopName ?? context.l10n.mapMarkerShop,
            snippet: widget.shopAddress,
          ),
        ),
        if (widget.userLat != null && widget.userLng != null)
          Marker(
            markerId: const MarkerId('me'),
            position: LatLng(widget.userLat!, widget.userLng!),
            icon: _meIcon != null
                ? BitmapDescriptor.bytes(_meIcon!, imagePixelRatio: _dpr)
                : BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure,
                  ),
            infoWindow: InfoWindow(title: context.l10n.mapMarkerMe),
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
