import '../entities/device_position.dart';

/// 定位源抽象：geolocator 实现藏在 data 层，测试用 FakePositionSource。
/// 流语义：持续推位置；权限被拒/定位关闭时抛 [PositionSourceException]。
abstract interface class PositionSource {
  Stream<DevicePosition> watch();

  /// 打开本 App 的设置页（权限被「不再询问」后引导用户手动开启）
  Future<void> openAppSettings();

  /// 打开系统定位开关页（定位服务被关闭时引导）
  Future<void> openLocationSettings();
}

class PositionSourceException implements Exception {
  const PositionSourceException(this.reason);

  /// denied / deniedForever / serviceDisabled
  final String reason;
}
