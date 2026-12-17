import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';

sealed class TodayJobsEvent extends Equatable {
  const TodayJobsEvent();

  @override
  List<Object?> get props => const [];
}

/// 进入主页：订阅工单流。
final class TodayJobsStarted extends TodayJobsEvent {
  const TodayJobsStarted();
}

/// 手动「同步」按钮。
final class TodayJobsSyncRequested extends TodayJobsEvent {
  const TodayJobsSyncRequested();
}

/// 同步失败（自动刷新或手动同步）：由 Bloc 内部 add，用于把错误落到 UI。
final class TodayJobsSyncFailed extends TodayJobsEvent {
  const TodayJobsSyncFailed(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
