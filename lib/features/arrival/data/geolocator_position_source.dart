import 'package:geolocator/geolocator.dart';

import '../domain/entities/device_position.dart';
import '../domain/repositories/position_source.dart';

/// geolocator 实现：权限请求 → 位置流。
class GeolocatorPositionSource implements PositionSource {
  const GeolocatorPositionSource();

  static const _settings = LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 5, // 移动 ≥5m 才推新位置，省电量
  );

  @override
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Stream<DevicePosition> watch() async* {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const PositionSourceException('serviceDisabled');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const PositionSourceException('denied');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const PositionSourceException('deniedForever');
    }
    yield* Geolocator.getPositionStream(locationSettings: _settings).map(
      (p) => DevicePosition(
        lat: p.latitude,
        lng: p.longitude,
        accuracyM: p.accuracy,
      ),
    );
  }
}
