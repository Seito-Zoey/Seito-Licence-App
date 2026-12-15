import '../../../today_jobs/domain/entities/job.dart';
import '../../../today_jobs/domain/entities/job_status.dart';

/// 1h 预订冲突检测（PRD P05）：点「我現在過去」时列出
/// 预订时间落在 `[now, now+window]` 内、仍未完成且未被转派的預訂單。
/// 纯函数便于穷举测试；排除当前工单自身。
List<Job> findUpcomingBookings(
  List<Job> jobs, {
  required String excludingJobId,
  required DateTime now,
  Duration window = const Duration(hours: 1),
}) {
  return jobs.where((j) {
      if (j.jobId == excludingJobId) return false;
      if (j.myStatus == JobStatus.completed ||
          j.myStatus == JobStatus.removedByServer) {
        return false;
      }
      final at = j.expectedArriveAt;
      if (at == null) return false;
      final diff = at.difference(now);
      return diff >= Duration.zero && diff <= window;
    }).toList()
    ..sort((a, b) => a.expectedArriveAt!.compareTo(b.expectedArriveAt!));
}
