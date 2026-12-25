import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../../shared/logging/app_logger.dart';
import '../domain/entities/device_position.dart';
import '../domain/repositories/position_source.dart';

/// geolocator 实现：权限请求 → 位置流。
class GeolocatorPositionSource implements PositionSource {
  const GeolocatorPositionSource({AppLogger? logger}) : _logger = logger;

  final AppLogger? _logger;

  // Android 走 LocationManager（无 GMS 机型也可用）；iOS 用 AppleSettings。
  static LocationSettings get _settings =>
      defaultTargetPlatform == TargetPlatform.iOS
      ? AppleSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5, // 移动 ≥5m 才推新位置，省电量
        )
      : AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
          forceLocationManager: true,
        );

  @override
  Future<DevicePosition?> lastKnown() async {
    final p = await Geolocator.getLastKnownPosition();
    if (p == null) return null;
    return DevicePosition(
      lat: p.latitude,
      lng: p.longitude,
      accuracyM: p.accuracy,
    );
  }

  @override
  Future<DevicePosition> current() async {
    await _ensurePermission();
    // 分通道兜底：GMS 机走 Fused 最快；非 GMS 机 NETWORK_PROVIDER 常死
    // （无 Google 网络定位服务），依次退到 LocationManager medium(网络) → high(GPS)。
    final attempts = <LocationSettings>[
      if (defaultTargetPlatform == TargetPlatform.iOS)
        AppleSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 10),
        )
      else ...[
        AndroidSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 8),
        ),
        AndroidSettings(
          accuracy: LocationAccuracy.medium,
          forceLocationManager: true,
          timeLimit: const Duration(seconds: 8),
        ),
        AndroidSettings(
          accuracy: LocationAccuracy.high,
          forceLocationManager: true,
          timeLimit: const Duration(seconds: 15),
        ),
      ],
    ];
    Object? lastError;
    for (var i = 0; i < attempts.length; i++) {
      try {
        final p = await Geolocator.getCurrentPosition(
          locationSettings: attempts[i],
        );
        _logger?.info('geo.current_ok', {
          'channel': i,
          // 坐标截 3 位小数（~110m）：AppLogger 禁落坐标原文；
          // 粒度仍够分辨 GCJ-02/WGS-84 的 ~600m 偏移
          'lat': double.parse(p.latitude.toStringAsFixed(3)),
          'lng': double.parse(p.longitude.toStringAsFixed(3)),
          'accuracyM': p.accuracy,
        });
        return DevicePosition(
          lat: p.latitude,
          lng: p.longitude,
          accuracyM: p.accuracy,
        );
      } on Object catch (e) {
        _logger?.warn('geo.current_fail', {'channel': i, 'error': '$e'});
        lastError = e;
      }
    }
    throw PositionSourceException('timeout:$lastError');
  }

  @override
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Stream<DevicePosition> watch({bool coarse = false}) async* {
    await _ensurePermission();
    // coarse：Fused 网络定位 + 100m 过滤，不拉 GNSS——给列表距离用；
    // 默认档 forceLocationManager + high，围栏判定要精确位置。
    final settings = coarse
        ? (defaultTargetPlatform == TargetPlatform.iOS
              ? AppleSettings(
                  accuracy: LocationAccuracy.medium,
                  distanceFilter: 100,
                )
              : AndroidSettings(
                  accuracy: LocationAccuracy.medium,
                  distanceFilter: 100,
                ))
        : _settings;
    yield* Geolocator.getPositionStream(locationSettings: settings).map(
      (p) => DevicePosition(
        lat: p.latitude,
        lng: p.longitude,
        accuracyM: p.accuracy,
      ),
    );
  }

  Future<void> _ensurePermission() async {
    final serviceOn = await Geolocator.isLocationServiceEnabled();
    _logger?.info('geo.service_enabled', {'enabled': serviceOn});
    if (!serviceOn) {
      throw const PositionSourceException('serviceDisabled');
    }
    var permission = await Geolocator.checkPermission();
    _logger?.info('geo.permission', {'status': permission.name});
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      _logger?.info('geo.permission_after_request', {
        'status': permission.name,
      });
    }
    if (permission == LocationPermission.denied) {
      throw const PositionSourceException('denied');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const PositionSourceException('deniedForever');
    }
  }
}
