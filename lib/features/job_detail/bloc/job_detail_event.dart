import 'package:equatable/equatable.dart';

sealed class JobDetailEvent extends Equatable {
  const JobDetailEvent();

  @override
  List<Object?> get props => const [];
}

/// 点「我現在過去」：先查 1h 预订冲突再弹确认。
final class JobDetailDepartRequested extends JobDetailEvent {
  const JobDetailDepartRequested();
}

/// 弹窗里点「確認前往」。
final class JobDetailDepartConfirmed extends JobDetailEvent {
  const JobDetailDepartConfirmed();
}

/// 弹窗取消/关闭。
final class JobDetailDepartDismissed extends JobDetailEvent {
  const JobDetailDepartDismissed();
}

/// enRoute 状态下点「取消前往」。
final class JobDetailDepartCancelRequested extends JobDetailEvent {
  const JobDetailDepartCancelRequested();
}
