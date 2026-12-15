import 'package:equatable/equatable.dart';

import 'job.dart';
import 'job_status.dart';

/// 「待處理 X / 已完成 X」统计胶囊数据（P04）。统计口径属于业务规则，不放 Widget。
class JobStats extends Equatable {
  const JobStats({required this.pending, required this.completed});

  final int pending;
  final int completed;

  static JobStats of(List<Job> jobs) {
    var pending = 0, completed = 0;
    for (final job in jobs) {
      if (job.myStatus == JobStatus.completed) {
        completed++;
      } else if (job.myStatus != JobStatus.removedByServer) {
        pending++;
      }
    }
    return JobStats(pending: pending, completed: completed);
  }

  @override
  List<Object?> get props => [pending, completed];
}
