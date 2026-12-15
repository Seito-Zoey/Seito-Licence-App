import 'job_action.dart';
import '../entities/job_status.dart';

/// 非法迁移：Bloc 层 catch 后转审计日志；表内不存在的边一律视为非法。
class IllegalJobTransition implements Exception {
  const IllegalJobTransition({required this.from, required this.action});

  final JobStatus from;
  final JobAction action;
}

/// 工单主流程迁移表：唯一裁决「某状态下某动作是否合法」的地方。
/// 迁移理由见 docs/02-state-machines.md §1；改表必须同步改测试与文档。
abstract final class JobStateMachine {
  static const Map<JobStatus, Map<JobAction, JobStatus>> transitions = {
    JobStatus.pending: {
      JobAction.depart: JobStatus.enRoute,
      // 前往非强制：pending 可直接到场
      JobAction.arrive: JobStatus.onSite,
      JobAction.serverRemove: JobStatus.removedByServer,
    },
    JobStatus.enRoute: {
      // 再点一次取消前往
      JobAction.cancelDepart: JobStatus.pending,
      JobAction.arrive: JobStatus.onSite,
      JobAction.serverRemove: JobStatus.removedByServer,
    },
    JobStatus.onSite: {
      // PRD P06：確認到達後可再點擊取消回到前往中
      JobAction.cancelArrive: JobStatus.enRoute,
      JobAction.startRepair: JobStatus.repairing,
      JobAction.serverRemove: JobStatus.removedByServer,
    },
    JobStatus.repairing: {
      JobAction.sign: JobStatus.awaitingSign,
      JobAction.serverRemove: JobStatus.removedByServer,
    },
    JobStatus.awaitingSign: {
      JobAction.submit: JobStatus.completed,
      JobAction.backToRepair: JobStatus.repairing,
      JobAction.serverRemove: JobStatus.removedByServer,
    },
    JobStatus.completed: {},
    JobStatus.removedByServer: {},
  };

  static bool can(JobStatus from, JobAction action) =>
      transitions[from]?.containsKey(action) ?? false;

  static JobStatus next(JobStatus from, JobAction action) {
    final to = transitions[from]?[action];
    if (to == null) {
      throw IllegalJobTransition(from: from, action: action);
    }
    return to;
  }

  static List<JobAction> actionsFrom(JobStatus status) =>
      transitions[status]?.keys.toList() ?? const [];
}
