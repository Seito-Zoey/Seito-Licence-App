/// 工单动作（docs/02-state-machines.md §1）。
/// 「前往」非必经；`serverRemove` 由推送/快照驱动，不由用户触发。
enum JobAction {
  depart,
  cancelDepart,
  arrive,
  cancelArrive,
  startRepair,
  sign,
  backToRepair,
  submit,
  serverRemove,
}
