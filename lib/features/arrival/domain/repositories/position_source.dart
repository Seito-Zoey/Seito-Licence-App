import '../entities/device_position.dart';

/// 定位源抽象：geolocator 实现藏在 data 层，测试用 FakePositionSource。
/// 流语义：持续推位置；权限被拒/定位关闭时抛 [PositionSourceException]。
abstract interface class PositionSource {
  /// [coarse] = true：低频低精度档（网络定位 + 大 distanceFilter），
  /// 供列表页距离展示等场景，避免长开 GNSS 耗电；
  /// false = 高精度档（围栏判定等需要精度的场景）。
  Stream<DevicePosition> watch({bool coarse = false});

  /// 最近一次已知定位（系统缓存，不触发新定位）；无缓存返回 null。
  /// 用于列表页「距離」展示，不能用 watch()（会等一次新 fix）。
  Future<DevicePosition?> lastKnown();

  /// 一次性当前定位：走完整权限检查（未授权会弹系统框），拿到一次 fix 即返回；
  /// 被拒/定位关闭抛 [PositionSourceException]。列表页距离用它在 lastKnown 为空时兜底。
  Future<DevicePosition> current();

  /// 打开本 App 的设置页（权限被「不再询问」后引导用户手动开启）
  Future<void> openAppSettings();

  /// 打开系统定位开关页（定位服务被关闭时引导）
  Future<void> openLocationSettings();
}

class PositionSourceException implements Exception {
  const PositionSourceException(this.reason);

  /// denied / deniedForever / serviceDisabled / timeout:<底层原因>
  final String reason;

  @override
  String toString() => 'PositionSourceException($reason)';
}
