/// 工单流转状态（docs/02-state-machines.md §1）。
enum JobStatus {
  pending,
  enRoute,
  onSite,
  repairing,
  awaitingSign,
  completed,

  /// 服务端转派/删除：本地保留只读，卡片置灰。
  removedByServer,
}
