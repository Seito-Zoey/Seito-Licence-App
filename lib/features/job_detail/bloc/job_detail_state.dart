import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../../today_jobs/domain/entities/job.dart';

sealed class JobDetailState extends Equatable {
  const JobDetailState(this.job);

  /// 各态都持有当前工单（状态迁移后更新 myStatus）。
  final Job job;

  @override
  List<Object?> get props => [job];
}

/// 默认渲染态。
final class JobDetailReady extends JobDetailState {
  const JobDetailReady(super.job);
}

/// 正在拉今日工单做冲突检测（按钮转圈）。
final class JobDetailChecking extends JobDetailState {
  const JobDetailChecking(super.job);
}

/// 待用户确认弹窗；`conflicts` 为空 = 无冲突的普通确认框。
final class JobDetailConfirming extends JobDetailState {
  const JobDetailConfirming(super.job, this.conflicts);

  final List<Job> conflicts;

  @override
  List<Object?> get props => [job, conflicts];
}

/// depart / cancelDepart 调用中。
final class JobDetailSubmitting extends JobDetailState {
  const JobDetailSubmitting(super.job);
}

/// 流转失败：页面继续显示，view 负责弹 SnackBar。
final class JobDetailFailure extends JobDetailState {
  const JobDetailFailure(super.job, this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [job, failure];
}
