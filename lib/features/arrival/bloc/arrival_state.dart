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

/// 「一人一单」预检中（fetchTodayJobs + findActiveJobs）——
/// 与写库的 Submitting 分开，对齐 JobDetailBloc 的 JobDetailChecking。
final class ArrivalChecking extends ArrivalState {
  const ArrivalChecking(super.job);
}

final class ArrivalSubmitting extends ArrivalState {
  const ArrivalSubmitting(super.job);
}

/// 已到達（onSite）：页面保留显示「取消到達」入口。
final class ArrivalConfirmed extends ArrivalState {
  const ArrivalConfirmed(super.job);
}

/// 名下已有在途工單：阻断型弹窗（「一人一单」客户端预检），
/// 关闭后经 ArrivalBlockedDismissed 回 ArrivalReady。
final class ArrivalBlocked extends ArrivalState {
  const ArrivalBlocked(super.job, this.activeJobs);

  final List<Job> activeJobs;

  @override
  List<Object?> get props => [job, activeJobs];
}

final class ArrivalFailure extends ArrivalState {
  const ArrivalFailure(super.job, this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [job, failure];
}
