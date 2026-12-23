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

/// pending 下点「到場確認」（PRD「非強制」直达場入口）：
/// 与 depart 同套预检（在途单阻断 + 1h 预订警告），确认后导航 P06。
final class JobDetailGoArrivalRequested extends JobDetailEvent {
  const JobDetailGoArrivalRequested();
}

/// enRoute 状态下点「取消前往」。
final class JobDetailDepartCancelRequested extends JobDetailEvent {
  const JobDetailDepartCancelRequested();
}

/// onSite 状态下点「取消到場」（回退 enRoute，释放「一人一单」占用）。
final class JobDetailArriveCancelRequested extends JobDetailEvent {
  const JobDetailArriveCancelRequested();
}

/// 内部事件：WS 推来与本单相关的 job.*（bloc 已按 jobId 过滤）。
/// `type` 为原始事件名；assignee 字段透传用于 reassigned 归属判断。
final class JobDetailServerChanged extends JobDetailEvent {
  const JobDetailServerChanged({
    required this.type,
    this.fromAssigneeId,
    this.toAssigneeId,
  });

  final String type;
  final String? fromAssigneeId;
  final String? toAssigneeId;

  @override
  List<Object?> get props => [type, fromAssigneeId, toAssigneeId];
}
