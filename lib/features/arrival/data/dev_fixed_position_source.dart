import '../domain/entities/device_position.dart';
import '../domain/repositories/position_source.dart';

/// 开发用固定定位源：`--dart-define=DEV_LAT=22.2988 --dart-define=DEV_LNG=114.1722`
/// 时替换 GeolocatorPositionSource。室内/无 GMS 设备验证距离与围栏用，
/// 不进生产（不传参时 di 不启用）。
class DevFixedPositionSource implements PositionSource {
  const DevFixedPositionSource({required this.lat, required this.lng});

  final double lat;
  final double lng;

  DevicePosition get _pos =>
      DevicePosition(lat: lat, lng: lng, accuracyM: 1);

  @override
  Future<DevicePosition?> lastKnown() async => _pos;

  @override
  Future<DevicePosition> current() async => _pos;

  @override
  Stream<DevicePosition> watch({bool coarse = false}) => Stream.value(_pos);

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}
}
