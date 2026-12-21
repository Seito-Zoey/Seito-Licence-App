import 'package:equatable/equatable.dart';

import '../domain/entities/device_position.dart';

sealed class ArrivalEvent extends Equatable {
  const ArrivalEvent();

  @override
  List<Object?> get props => const [];
}

/// 弹窗确认「到達」：携带当前定位（Bloc 复核 ≤100m 才放行）。
final class ArrivalConfirmRequested extends ArrivalEvent {
  const ArrivalConfirmRequested(this.position);

  final DevicePosition position;

  @override
  List<Object?> get props => [position];
}

/// 到達後再點擊取消（PRD：再次點擊取消回到原狀態）。
final class ArrivalCancelRequested extends ArrivalEvent {
  const ArrivalCancelRequested();
}

/// 在途阻断弹窗已关闭：复位 ArrivalReady 让按钮重新可用。
final class ArrivalBlockedDismissed extends ArrivalEvent {
  const ArrivalBlockedDismissed();
}
