import '../entities/device_position.dart';

/// 定位源抽象：geolocator 实现藏在 data 层，测试用 FakePositionSource。
/// 流语义：持续推位置；权限被拒/定位关闭时抛 [PositionSourceException]。
abstract interface class PositionSource {
  Stream<DevicePosition> watch();
}

class PositionSourceException implements Exception {
  const PositionSourceException(this.reason);

  /// denied / deniedForever / serviceDisabled
  final String reason;
}
