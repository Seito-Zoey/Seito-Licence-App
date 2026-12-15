/// 5 色分类（PRD P04）：由服务端下发，前端只渲染颜色。
enum JobCategory {
  /// 红框/浅红底 — 緊急工單
  urgent,

  /// 绿框/浅绿底 — 有預訂時間
  bookedToday,

  /// 蓝框/浅蓝底 — 沒有保養客戶
  noMa,

  /// 黄框/浅黄底 — 有預訂時間但不是今天
  bookedFuture,

  /// 灰框/纯白底 — 普通維修項目
  normal,
}
