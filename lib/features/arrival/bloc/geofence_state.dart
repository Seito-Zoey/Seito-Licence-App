import 'package:equatable/equatable.dart';

import '../domain/entities/device_position.dart';

/// 围栏派生态：纯 UI 消费，不含业务判断结果之外的字段。
sealed class GeofenceState extends Equatable {
  const GeofenceState();

  @override
  List<Object?> get props => const [];
}

/// 尚未拿到首个定位。
final class GeofenceLocating extends GeofenceState {
  const GeofenceLocating();
}

final class GeofenceLocated extends GeofenceState {
  const GeofenceLocated({
    required this.position,
    required this.distanceM,
    required this.withinFence,
    required this.lowAccuracy,
  });

  final DevicePosition position;
  final double distanceM;

  /// 距离 ≤ 围栏半径 且精度可信（accuracy ≤ 阈值）。
  final bool withinFence;

  /// 精度差（>50m）：即使距离达标也不放行，给提示不死锁。
  final bool lowAccuracy;

  @override
  List<Object?> get props => [position, distanceM, withinFence, lowAccuracy];
}

/// 定位不可用：权限拒绝/永久拒绝/定位服务关闭。
final class GeofenceUnavailable extends GeofenceState {
  const GeofenceUnavailable(this.reason);

  /// PositionSourceException.reason: denied / deniedForever / serviceDisabled
  final String reason;

  @override
  List<Object?> get props => [reason];
}
