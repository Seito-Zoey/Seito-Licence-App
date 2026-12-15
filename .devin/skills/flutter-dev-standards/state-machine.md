# 工单状态机

> 《Flutter 开发规范》分册 · 返回索引：[SKILL.md](SKILL.md)
>
> 本册回答：工单有哪些状态、什么动作能从哪走到哪、Guard 怎么放、非法迁移怎么处理。

## 3. 状态机规范（工单流转）

### 3.1 状态与动作：两个枚举，放在 Domain

```dart
// lib/features/work_order/domain/state_machine/work_order_status.dart
enum WorkOrderStatus {
  pending,                 // 待接单
  accepted,                // 已接单
  enRoute,                 // 前往中
  onSite,                  // 已到场
  repairing,               // 维修中
  waitingParts,            // 待料
  awaitingCustomerConfirm, // 待客户确认
  completed,               // 已完成（终态）
  cancelled,               // 已取消（终态）
  unknown,                 // 协议升级兜底：未知状态只能看，不能推进（终态）
}

enum WorkOrderAction {
  accept,
  depart,
  arrive,
  startRepair,
  waitForParts,
  resumeRepair,
  submitForConfirm,
  customerConfirm,
  rework,
  reassign,
  cancel,
}
```

规则：

- 枚举里**只放机器可读的值**，不写 `label`、不写颜色、不写图标
  （展示名在 UI 层 switch → l10n，见 [i18n.md](i18n.md) §5.2）。
- 新增状态 / 动作时，必须同步补迁移表 + 补测试（§3.6），三处缺一不可。

### 3.2 迁移表：唯一事实来源

```dart
// lib/features/work_order/domain/state_machine/work_order_state_machine.dart
class WorkOrderStateMachine {
  const WorkOrderStateMachine._();

  static const Map<WorkOrderStatus, Map<WorkOrderAction, WorkOrderStatus>>
      transitions = {
    WorkOrderStatus.pending: {
      WorkOrderAction.accept: WorkOrderStatus.accepted,
      WorkOrderAction.cancel: WorkOrderStatus.cancelled,
    },
    WorkOrderStatus.accepted: {
      WorkOrderAction.depart: WorkOrderStatus.enRoute,
      WorkOrderAction.reassign: WorkOrderStatus.pending,
      WorkOrderAction.cancel: WorkOrderStatus.cancelled,
    },
    WorkOrderStatus.enRoute: {
      WorkOrderAction.arrive: WorkOrderStatus.onSite,
      WorkOrderAction.reassign: WorkOrderStatus.pending,
      WorkOrderAction.cancel: WorkOrderStatus.cancelled,
    },
    WorkOrderStatus.onSite: {
      WorkOrderAction.startRepair: WorkOrderStatus.repairing,
      WorkOrderAction.reassign: WorkOrderStatus.pending,
      WorkOrderAction.cancel: WorkOrderStatus.cancelled,
    },
    WorkOrderStatus.repairing: {
      WorkOrderAction.waitForParts: WorkOrderStatus.waitingParts,
      WorkOrderAction.submitForConfirm: WorkOrderStatus.awaitingCustomerConfirm,
      WorkOrderAction.cancel: WorkOrderStatus.cancelled,
    },
    WorkOrderStatus.waitingParts: {
      WorkOrderAction.resumeRepair: WorkOrderStatus.repairing,
      WorkOrderAction.cancel: WorkOrderStatus.cancelled,
    },
    WorkOrderStatus.awaitingCustomerConfirm: {
      WorkOrderAction.customerConfirm: WorkOrderStatus.completed,
      WorkOrderAction.rework: WorkOrderStatus.repairing,
      WorkOrderAction.cancel: WorkOrderStatus.cancelled,
    },
    WorkOrderStatus.completed: {},
    WorkOrderStatus.cancelled: {},
    WorkOrderStatus.unknown: {},
  };

  static bool can(WorkOrderStatus from, WorkOrderAction action) =>
      transitions[from]?.containsKey(action) ?? false;

  static WorkOrderStatus next(WorkOrderStatus from, WorkOrderAction action) {
    final to = transitions[from]?[action];
    if (to == null) {
      throw IllegalWorkOrderTransition(from: from, action: action);
    }
    return to;
  }

  static List<WorkOrderAction> actionsFrom(WorkOrderStatus status) =>
      transitions[status]?.keys.toList(growable: false) ?? const [];
}

class IllegalWorkOrderTransition implements Exception {
  const IllegalWorkOrderTransition({required this.from, required this.action});

  final WorkOrderStatus from;
  final WorkOrderAction action;

  @override
  String toString() => 'IllegalWorkOrderTransition: $from --${action.name}--> ?';
}
```

硬规则：

- **迁移表是唯一事实来源**。禁止在 Bloc、UseCase、Widget 里再写一份 `if/switch` 判断
  「这个状态能不能做这个动作」。
- 表里**只能出现 `status → action → status`**，不写副作用；副作用放 UseCase。
- 终态（`completed` / `cancelled` / `unknown`）必须显式给空 Map，不许省略，方便测试穷举。

> **主流程与主按钮**：当前 App 只暴露主流程的单个前进动作（`primaryActionFor`）：
> `pending → accept → accepted → depart → enRoute → arrive → onSite → startRepair →
> repairing → submitForConfirm → awaitingCustomerConfirm → customerConfirm → completed`。
> 次按钮（改派 / 待料 / 返工 / 取消）不在 PDF v0.3 的主流程里，但现实外勤会遇到；
> 迁移先保留，UI 暂不暴露。等流程优化后再决定是打开还是删除，**不要直接删**。

### 3.3 Guard：表管「能不能走」，Guard 管「条件够不够」

表只能表达结构合法性；业务前置条件（必须拍照、必须填维修结果）用 Guard：

```dart
class WorkOrderGuard {
  const WorkOrderGuard(this.order);
  final WorkOrder order;

  bool check(WorkOrderAction action) => switch (action) {
        WorkOrderAction.accept => order.assigneeId == null,
        WorkOrderAction.submitForConfirm =>
          order.photos.isNotEmpty && order.items.every((i) => i.hasResult),
        WorkOrderAction.customerConfirm => order.customerSignature != null,
        _ => true,
      };
}
```

- Guard 是**纯函数**（只读 `order` + 上下文），不许发请求。
- Bloc 里的判定顺序固定：`stateMachine.can(...)` → `guard.check(...)` → 调 UseCase
  （见 [bloc.md](bloc.md) §2.3）。
- 服务端仍要再校验一次（客户端校验只为体验，不为安全）。

### 3.4 非法迁移怎么处理

- **Debug**：直接 `throw IllegalWorkOrderTransition`（`assert` 或异常都行），让问题在开发期暴露。
- **Release**：捕获后**不 emit、不改状态**，记录日志
  （`log('illegal transition ...', name: 'fsm')`），可选上报埋点。
  **禁止**「猜一个状态继续跑」。
- 服务端返回的状态如果不在枚举里（协议升级）：映射为 `WorkOrderStatus.unknown` 兜底，
  并让页面显示「请升级 App」，不要静默当成功。

### 3.5 每次流转必须留痕

- UseCase 负责写 `WorkOrderStatusChange`（from / to / action / operatorId / at / remark），
  经 Repository 持久化并同步服务端。
- **审计不依赖 UI**：不许「页面点了才记一条」，重试 / 推送补单也要有记录。
- 时间统一用 UTC 存储，展示时按设备时区格式化（[i18n.md](i18n.md) §5.4）。
- 审计表与日志的分工见 [logging.md](logging.md) §7.7。

### 3.6 状态机必须穷举测试

```dart
test('迁移表覆盖所有状态，且终态无出边', () {
  for (final status in WorkOrderStatus.values) {
    expect(
      WorkOrderStateMachine.transitions.containsKey(status),
      isTrue,
      reason: '$status 没有在迁移表里登记',
    );
  }
  expect(WorkOrderStateMachine.actionsFrom(WorkOrderStatus.completed), isEmpty);
  expect(WorkOrderStateMachine.actionsFrom(WorkOrderStatus.cancelled), isEmpty);
});

test('所有 (状态, 动作) 组合都有明确结果', () {
  for (final status in WorkOrderStatus.values) {
    for (final action in WorkOrderAction.values) {
      final can = WorkOrderStateMachine.can(status, action);
      if (can) {
        expect(() => WorkOrderStateMachine.next(status, action), returnsNormally);
      } else {
        expect(
          () => WorkOrderStateMachine.next(status, action),
          throwsA(isA<IllegalWorkOrderTransition>()),
        );
      }
    }
  }
});
```
