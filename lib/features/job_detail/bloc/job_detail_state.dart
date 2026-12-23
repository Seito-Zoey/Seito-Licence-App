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
/// `forArrival=true`：确认的是「到場確認」入口（pending 直达場），
/// 确认后导航 P06 而非发 depart。
final class JobDetailConfirming extends JobDetailState {
  const JobDetailConfirming(super.job, this.conflicts, {this.forArrival = false});

  final List<Job> conflicts;
  final bool forArrival;

  @override
  List<Object?> get props => [job, conflicts, forArrival];
}

/// 名下已有在途工單：阻断型弹窗（「一人一单」客户端预检），
/// 关闭后回 Ready；`activeJobs` 为占用中的工單列表。
final class JobDetailBlocked extends JobDetailState {
  const JobDetailBlocked(super.job, this.activeJobs);

  final List<Job> activeJobs;

  @override
  List<Object?> get props => [job, activeJobs];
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

/// 工单被移除的原因（WS 事件驱动）。
enum JobDetailRemovedReason {
  /// job.deleted / 重拉 404：服务端已删除该单。
  deleted,

  /// job.reassigned(fromAssigneeId=我)：单已转派给其他同事。
  reassigned,
}

/// 正在看的工单从服务端消失（被删/被转派）：view 弹提示后退出详情页。
final class JobDetailRemoved extends JobDetailState {
  const JobDetailRemoved(super.job, this.reason);

  final JobDetailRemovedReason reason;

  @override
  List<Object?> get props => [job, reason];
}
