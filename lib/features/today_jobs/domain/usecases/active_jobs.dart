import '../entities/job.dart';
import '../entities/job_status.dart';

/// 「一人一单」客户端预检：列出员工名下仍「进行中」的工单
/// （前往途中 / 已到場 / 維修中 / 待簽收——到场后未完成都算占用）。
/// 服务端目前不做此约束，这里是前端防呆的第一道（双设备 / 后台
/// 改派仍可能绕过，服务端 staffStatusPatch 二期兜底）。
/// 排除当前工单自身（自己的 enRoute → arrive 不算冲突）。
/// 纯函数便于穷举测试。
List<Job> findActiveJobs(
  List<Job> jobs, {
  required String excludingJobId,
}) {
  return jobs.where((j) {
    if (j.jobId == excludingJobId) return false;
    return switch (j.myStatus) {
      JobStatus.enRoute ||
      JobStatus.onSite ||
      JobStatus.repairing ||
      JobStatus.awaitingSign => true,
      _ => false,
    };
  }).toList();
}
