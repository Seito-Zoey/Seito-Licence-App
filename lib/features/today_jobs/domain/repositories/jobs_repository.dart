import '../entities/job.dart';

/// 今日工单数据源。实现：
/// - `FakeJobsRepository`（MOCK）
/// - `DriftJobsRepository`（快照落 drift + sync/snapshot 拉取，离线优先，见 docs/01 §5）
abstract interface class JobsRepository {
  /// 响应式列表：本地库变化（推送/快照/本地状态迁移）都会推新值。
  Stream<List<Job>> watchTodayJobs();

  /// 一次性读当前今日工单（详情页 1h 预订冲突检测等场景用）。
  Future<List<Job>> fetchTodayJobs();

  /// 手动「同步」：向服务端拉最新快照并写回本地。
  Future<void> refresh();

  /// 「我現在過去」：本地迁移 pending→enRoute 并记入 outbox（同步批次上传）。
  Future<void> depart(String jobId);

  /// 取消前往：enRoute→pending。
  Future<void> cancelDepart(String jobId);

  /// 「確認到達」：记录到达时间与 GPS 位置（PRD P06），
  /// pending/enRoute→onSite。服务端二次校验 ≤100m。
  Future<void> arrive(String jobId, {required double lat, required double lng});

  /// 取消到達：onSite→enRoute。
  Future<void> cancelArrive(String jobId);

  /// P21：客戶簽署提交（≤100m 服务端二次校验）→ completed。
  Future<void> submit(String jobId);
}
