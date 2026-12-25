# UI 规范

> 《Flutter 开发规范》分册 · 返回索引：[SKILL.md](SKILL.md)
>
> 本册回答：页面怎么拆、Widget 里不许写什么、Bloc 怎么接进页面。

## 4. UI 规范

### 4.1 Page / View / Widget 三层

| 文件 | 职责 | 是否 import Bloc |
|---|---|---|
| `xxx_page.dart` | 创建 Bloc、`BlocBuilder` / `BlocListener`、路由参数 | ✅ |
| `xxx_view.dart` | 纯展示：接收数据 + 回调，**不知道 Bloc 存在** | ❌ |
| `widgets/xxx_card.dart` | 可复用展示组件 | ❌ |

```dart
// work_order_detail_page.dart
class WorkOrderDetailPage extends StatelessWidget {
  const WorkOrderDetailPage({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => WorkOrderBloc(
        loadWorkOrder: context.read<LoadWorkOrder>(),
        advanceWorkOrder: context.read<AdvanceWorkOrder>(),
      )..add(WorkOrderStarted(orderId)),
      child: BlocConsumer<WorkOrderBloc, WorkOrderState>(
        listenWhen: (p, c) => p != c,
        listener: (context, state) => _handleSideEffect(context, state),
        builder: (context, state) => switch (state) {
          WorkOrderInitial() || WorkOrderLoadInProgress() => const LoadingView(),
          WorkOrderLoadFailure(:final failure) => ErrorView(failure: failure),
          WorkOrderLoadSuccess(:final order, :final isSubmitting) => WorkOrderView(
              order: order,
              isSubmitting: isSubmitting,
              onAction: (action) =>
                  context.read<WorkOrderBloc>().add(WorkOrderActionRequested(action)),
            ),
        },
      ),
    );
  }
}
```

```dart
// work_order_view.dart —— 不 import bloc，可独立 preview / widget test
class WorkOrderView extends StatelessWidget {
  const WorkOrderView({
    super.key,
    required this.order,
    required this.isSubmitting,
    required this.onAction,
  });

  final WorkOrder order;
  final bool isSubmitting;
  final ValueChanged<WorkOrderAction> onAction;

  @override
  Widget build(BuildContext context) {
    final actions = WorkOrderStateMachine.actionsFrom(order.status);
    return Column(
      children: [
        for (final action in actions)
          ActionButton(
            label: context.l10n.actionLabel(action),
            enabled: !isSubmitting,
            onPressed: () => onAction(action),
          ),
      ],
    );
  }
}
```

好处：`WorkOrderView` 可以脱离 Bloc 做 golden test / preview；页面逻辑只剩装配。

### 4.2 UI 层禁止

- ❌ `if (order.status == WorkOrderStatus.accepted)` 这种散落判断 →
  用 `actionsFrom(status)` 或 `stateMachine.can(...)`（见 [state-machine.md](state-machine.md) §3.2）。
- ❌ 在 Widget 里算金额、算是否超时、算能不能提交（属于 Domain）。
- ❌ 在 Widget 里 `await` 业务请求后 `bloc.add`；`add` 是同步的，结果从 state 回来。
- ❌ 用 `GlobalKey` 跨页面调方法；跨页通信走 Bloc / 路由参数。
- ❌ `context.read` 出现在 `build()`（见 [bloc.md](bloc.md) §2.5）。
- ❌ 硬编码文案、硬编码颜色（颜色走主题，文案走 l10n，见 [i18n.md](i18n.md) §5.2）。

### 4.3 反例对照

```dart
// ❌ 业务判断长在 Widget 里
ElevatedButton(
  onPressed: order.status == WorkOrderStatus.pending &&
          order.assigneeId == null &&
          !isLoading
      ? () => bloc.add(AcceptRequested())
      : null,
  child: const Text('接单'),
)

// ✅ Widget 只消费状态机给出的动作列表 + 本地提交标志
for (final action in WorkOrderStateMachine.actionsFrom(order.status))
  ActionButton(
    label: context.l10n.actionLabel(action),
    enabled: !isSubmitting,
    onPressed: () => onAction(action),
  )
```

> 布局与尺寸规则（固定 vs 自适应、页面骨架、断点、安全区、双端）见
> [layout.md](layout.md) §4.4–§4.13。

### 4.x 图标与文字同行：一律垂直居中

图标与文字放在同一 Row 时，必须保证**字形视觉中线对齐**，不能只依赖默认排版：

`dart
Row(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.center, // 显式声明
  children: [
    Icon(Icons.near_me, size: 13, color: color),
    const SizedBox(width: 2),
    Text(label, style: TextStyle(fontSize: 11, height: 1.0, color: color)),
  ],
)
`

- Text 默认行高约 1.17：行框比字形大且字形不在行框正中，center 对齐的是行框而非
  字形，小字号 + 图标场景会出现「图标居上」。修复手段是文字 height: 1.0 收紧行框。
- 需要正常行距的多行文字不要加 height: 1.0；单行标签/徽章/状态行才用。
- 优先复用 UnderlineTextField、StatPill、_CategoryBadge 这类已对齐的公共组件，
  不要新写 InputDecorator.prefixIcon + isDense 的组合（它按 padding 区域居中，易错位）。

### 4.y 头部栏一律用 CommonAppBar，不手抄 AppBar

`lib/shared/widgets/common_app_bar.dart`（navy 底 + 白字，走 appBarTheme）：

- 子页：`CommonAppBar(title: ...)` —— 默认 AppBackButton + ⚙ SettingsMenuButton
- 根页/登录页：`CommonAppBar(title: ..., showBack: false, actions: [...])` ——
  showBack:false 同时压掉 AppBar 自动推断返回（canPop 时也不冒箭头）
- 需要额外动作（如 hardware_work_page「< 上一頁」）：传自定义 actions 列表，
  SettingsMenuButton 仍收尾，不要绕过组件裸写 AppBar
