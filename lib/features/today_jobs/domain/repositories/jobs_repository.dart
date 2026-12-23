import '../entities/job.dart';

/// 今日工单数据源。实现：
/// - `ApiJobsRepository`（`GET /jobs?status=OPEN`，服务端按 token 归我单）
abstract interface class JobsRepository {
  /// 响应式列表：本地库变化（推送/快照/本地状态迁移）都会推新值。
  Stream<List<Job>> watchTodayJobs();

  /// 一次性读当前今日工单（详情页 1h 预订冲突检测等场景用）。
  Future<List<Job>> fetchTodayJobs();

  /// 手动「同步」：向服务端拉最新快照并写回本地。
  Future<void> refresh();

  /// 单工单详情（`GET /jobs/{jobNo}`）：详情页收到 WS 事件后的重拉兜底
  /// （列表是 OPEN 域，工单被关/被删后拉列表分辨不出）。
  /// 返回 null = 工单已不存在（404）。
  Future<Job?> fetchJob(String jobId);

  /// 「我現在過去」：本地迁移 pending→enRoute 并记入 outbox（同步批次上传）。
  /// lat/lng 为预留字段（后端将记录出发位置）；取不到定位时可缺省。
  Future<void> depart(String jobId, {double? lat, double? lng});

  /// 取消前往：enRoute→pending。
  Future<void> cancelDepart(String jobId);

  /// 「確認到達」：记录到达时间与 GPS 位置（PRD P06），
  /// pending/enRoute→onSite。服务端二次校验 ≤100m。
  /// lat/lng 可选（服务端只记录不校验）；取不到定位可缺省。
  Future<void> arrive(String jobId, {double? lat, double? lng});

  /// 取消到達：onSite→enRoute。
  Future<void> cancelArrive(String jobId);

  /// P21：客戶簽署提交（≤100m 服务端二次校验）→ completed。
  Future<void> submit(String jobId);
}
