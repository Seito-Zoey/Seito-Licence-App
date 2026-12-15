import 'package:equatable/equatable.dart';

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
