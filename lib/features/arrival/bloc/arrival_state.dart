import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../../today_jobs/domain/entities/job.dart';

sealed class ArrivalState extends Equatable {
  const ArrivalState(this.job);

  final Job job;

  @override
  List<Object?> get props => [job];
}

/// 待确认（按钮可用性由 GeofenceCubit 决定）。
final class ArrivalReady extends ArrivalState {
  const ArrivalReady(super.job);
}

final class ArrivalSubmitting extends ArrivalState {
  const ArrivalSubmitting(super.job);
}

/// 已到達（onSite）：页面保留显示「取消到達」入口。
final class ArrivalConfirmed extends ArrivalState {
  const ArrivalConfirmed(super.job);
}

final class ArrivalFailure extends ArrivalState {
  const ArrivalFailure(super.job, this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [job, failure];
}
