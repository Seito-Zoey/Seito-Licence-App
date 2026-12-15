# Bloc 规范

> 《Flutter 开发规范》分册 · 返回索引：[SKILL.md](SKILL.md)
>
> 本册回答：用 Bloc 还是 Cubit、Event/State 怎么写、handler 里能做什么、
> 官方 lint 怎么配、Bloc 之间怎么协作。

## 2. Bloc 规范

### 2.1 Bloc 还是 Cubit：可以混用

**可以混用，这是 bloc 官方支持的用法。** 依据：

- `Cubit` 和 `Bloc` 都继承 `BlocBase`，`flutter_bloc` 的所有 widget
  （`BlocProvider` / `BlocBuilder` / `BlocListener` / `BlocSelector`）对两者通用。
- `BlocObserver` 同时观察两者：Cubit 走 `onChange`，Bloc 走 `onTransition`（带 event）。
- 官方 lint 里 `prefer_bloc` 与 `prefer_cubit` **两条规则同时存在**，文档明确说它们是
  「purely a stylistic rule」，团队可以选一种统一风格——反过来说，混用不是错误。

官方对两者的定位（[Bloc Concepts · Cubit vs. Bloc](https://bloclibrary.dev/bloc-concepts/)）：

| | 优势 | 代价 |
|---|---|---|
| `Cubit` | 简单：只定义 state + 方法，少写 event 类 | 没有 `Transition`，日志里只有 `Change {current, next}`，**不知道是谁触发的** |
| `Bloc` | 可追溯：`Transition` 带 event；支持 `EventTransformer`（debounce / throttle / sequential） | 多一层 event 类与 handler |

本项目的分工：

| 场景 | 选型 | 例子 |
|---|---|---|
| 会改变服务端事实 / 需要审计 / 多步流程 | `Bloc` | 工单流转、登录、提交维修结果、批量同步 |
| 纯本地 UI 状态，不落库、不需要追溯 | `Cubit` | 语言切换、主题、Tab 下标、筛选条件、表单展开 |

判断标准（按顺序问）：

1. 这个状态变化**会不会写服务端 / 进审计**？会 → `Bloc`。
2. 失败后需不需要知道**是哪个动作触发的**？需要 → `Bloc`。
3. 以上都否 → `Cubit`。

混用时的硬规则：

- **Cubit 不许承载业务流程**。不允许「先用 Cubit 写，复杂了再换 Bloc」——换的时候
  event 语义已经丢了，等于重写。
- **同一个 feature 内不要两套并存管同一份状态**（例如工单列表既有 `WorkOrderCubit`
  又有 `WorkOrderBloc`），否则状态会分叉。
- Cubit 同样走构造函数注入，同样要有 `blocTest`（`blocTest` 对 Cubit 也适用）。
- 命名统一：`XxxBloc` / `XxxCubit`，文件 `xxx_bloc.dart` / `xxx_cubit.dart`。

### 2.2 Event / State 必须是 sealed

```dart
sealed class WorkOrderEvent extends Equatable {
  const WorkOrderEvent();
  @override
  List<Object?> get props => const [];
}

final class WorkOrderStarted extends WorkOrderEvent {
  const WorkOrderStarted(this.orderId);
  final String orderId;
  @override
  List<Object?> get props => [orderId];
}

/// 状态机动作统一入口：所有「推进工单」都走这一个事件，
/// 保证 can() → guard → UseCase 只有一条路径。
final class WorkOrderActionRequested extends WorkOrderEvent {
  const WorkOrderActionRequested(this.action);
  final WorkOrderAction action;
  @override
  List<Object?> get props => [action];
}
```

```dart
sealed class WorkOrderState extends Equatable {
  const WorkOrderState();
  @override
  List<Object?> get props => const [];
}

final class WorkOrderInitial extends WorkOrderState {
  const WorkOrderInitial();
}

final class WorkOrderLoadInProgress extends WorkOrderState {
  const WorkOrderLoadInProgress();
}

final class WorkOrderLoadFailure extends WorkOrderState {
  const WorkOrderLoadFailure(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure];
}

final class WorkOrderLoadSuccess extends WorkOrderState {
  const WorkOrderLoadSuccess({
    required this.order,
    this.isSubmitting = false,
    this.failure,
  });

  final WorkOrder order;
  final bool isSubmitting;
  final Failure? failure;

  WorkOrderLoadSuccess copyWith({
    WorkOrder? order,
    bool? isSubmitting,
    Failure? failure,
    bool clearFailure = false,
  }) => WorkOrderLoadSuccess(
        order: order ?? this.order,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        failure: clearFailure ? null : (failure ?? this.failure),
      );

  @override
  List<Object?> get props => [order, isSubmitting, failure];
}
```

硬规则：

- **State 只放「渲染需要的快照 + 提交中标志 + 失败信息」**，不要放 `BuildContext`、
  `TextEditingController`、`StreamSubscription`。
- **State 不许带 `label` / `message` 这类已翻译文案**（见 [i18n.md](i18n.md)）。
- `Equatable.props` 必须包含所有参与渲染的字段，否则 `BlocBuilder` 会漏刷新。
- 事件分两类：**加载类**用具体事件（`WorkOrderStarted`），**状态机动作**统一用
  `WorkOrderActionRequested(action)`，不要为每个动作各造一个事件（否则 10 个动作 = 10 个
  handler，迁移表之外又长出一套分支）。动作需要额外参数时（如 `rework(reason)`），
  才单独定义 `WorkOrderReworkRequested(reason)`。
- **命名遵循 bloc 官方命名规范**（[Naming Conventions](https://bloclibrary.dev/naming-conventions/)）：
  - event 用**过去式**（`WorkOrderStarted` / `WorkOrderActionRequested`）；初始加载用
    `BlocSubject + Started`；禁止 `Initial` / `Increment` / `DoIncrement` 这类命名。
  - state 用 `BlocSubject + Verb + State`，后缀只允许 `Initial` / `InProgress` / `Success` /
    `Failure`（本项目：`WorkOrderInitial` / `WorkOrderLoadInProgress` /
    `WorkOrderLoadSuccess` / `WorkOrderLoadFailure`）。
  - 基类固定 `WorkOrderEvent` / `WorkOrderState`。
- `WorkOrderLoadSuccess` 里的 `failure` 表示「数据已加载、但最近一次动作失败」，是官方 FAQ
  「Handling Errors」里保留旧数据的做法；加载本身失败才用 `WorkOrderLoadFailure`。

### 2.3 handler 只做三件事：校验 → 调 UseCase → emit

```dart
class WorkOrderBloc extends Bloc<WorkOrderEvent, WorkOrderState> {
  WorkOrderBloc({
    required LoadWorkOrder loadWorkOrder,
    required AdvanceWorkOrder advanceWorkOrder,
  })  : _load = loadWorkOrder,
        _advance = advanceWorkOrder,
        super(const WorkOrderInitial()) {
    on<WorkOrderStarted>(_onStarted);
    on<WorkOrderActionRequested>(_onAction);
  }

  final LoadWorkOrder _load;
  final AdvanceWorkOrder _advance;

  Future<void> _onStarted(
    WorkOrderStarted event,
    Emitter<WorkOrderState> emit,
  ) async {
    emit(const WorkOrderLoadInProgress());
    try {
      final order = await _load(event.orderId);
      if (emit.isDone) return;
      emit(WorkOrderLoadSuccess(order: order));
    } on WorkOrderException catch (e) {
      if (emit.isDone) return;
      emit(WorkOrderLoadFailure(e.failure));
    }
  }

  Future<void> _onAction(
    WorkOrderActionRequested event,
    Emitter<WorkOrderState> emit,
  ) async {
    final current = state;
    if (current is! WorkOrderLoadSuccess || current.isSubmitting) return;
    final action = event.action;

    // 1) 结构合法性（迁移表）+ 业务前置条件（Guard），不通过直接丢弃
    //    见 state-machine.md §3.3 / §3.4
    if (!WorkOrderStateMachine.can(current.order.status, action)) return;
    if (!WorkOrderGuard(current.order).check(action)) return;

    // 2) 调 UseCase（Domain）
    emit(current.copyWith(isSubmitting: true, clearFailure: true));
    try {
      final updated = await _advance(orderId: current.order.id, action: action);
      if (emit.isDone) return;
      emit(WorkOrderLoadSuccess(order: updated));
    } on WorkOrderException catch (e) {
      if (emit.isDone) return;
      emit(current.copyWith(isSubmitting: false, failure: e.failure));
    }
  }
}
```

硬规则：

1. **每个 `await` 之后、`emit` 之前必须判 `emit.isDone`**（bloc 9 的 `Emitter.isDone`），
   否则 Bloc 已 `close()` 时 emit 会抛 `StateError`。
2. **防重入用 `EventTransformer`，不要只靠 `state.isSubmitting`**：按钮用 `droppable()`，
   有顺序要求的用 `sequential()`，搜索用 `restartable()` / `debounce()`。详见 §2.10。

   ```dart
   on<AuthLoginSubmitted>(_onLoginSubmitted, transformer: droppable());
   on<WorkOrderActionRequested>(_onAction, transformer: sequential());
   ```
3. **禁止在 handler 里做导航 / 弹窗 / Toast**，这些是 UI 副作用（见 §2.4）。
4. **禁止在 handler 里 `throw` 未捕获异常**。网络/解析错误在 `data` 层转成 `WorkOrderException`，
   Bloc 统一 `catch` 成 `Failure`。
5. **禁止 `emit` 与当前 state 相等的对象**（Equatable 会判等，但无意义的 emit 会污染 `blocTest`）。

### 2.4 一次性副作用（导航 / SnackBar / 弹窗）用 State + `BlocListener`

不要自造 `Stream<UiEvent>` 事件总线，也不要把 `GlobalKey<NavigatorState>` 塞进 Bloc。

```dart
BlocListener<WorkOrderBloc, WorkOrderState>(
  listenWhen: (previous, current) =>
      current is WorkOrderLoadSuccess &&
      current.failure != null &&
      previous != current,
  listener: (context, state) {
    final failure = (state as WorkOrderLoadSuccess).failure!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.messageFor(failure.code))),
    );
  },
  child: const WorkOrderView(),
)
```

- `listenWhen` 必须写，否则每次 state 变化都会重复弹提示。
- 提示文案在 UI 层用 `FailureCode` 查 l10n（[i18n.md](i18n.md) §5.2），
  **Bloc 只传 code，不传字符串**。
- 导航同理：`BlocListener` 里 `context.go(...)`，Bloc 只发「已完成」状态。

### 2.5 收窄重建

- 默认用 `BlocBuilder<WorkOrderBloc, WorkOrderState>` + `buildWhen`。
- 只关心某个字段时用 `BlocSelector`：

```dart
BlocSelector<WorkOrderBloc, WorkOrderState, bool>(
  selector: (state) => state is WorkOrderLoadSuccess && state.isSubmitting,
  builder: (context, isSubmitting) => SubmitButton(enabled: !isSubmitting),
)
```

- **禁止在 `build()` 里 `context.read<X>()` 做判断**；`build()` 只允许 `watch` / `select` /
  `BlocBuilder`。
- `context.read` 只出现在回调（`onPressed`）里，用来 `add` 事件。

### 2.6 依赖注入：构造函数注入 + `RepositoryProvider`

- Bloc / UseCase **一律构造函数注入**，禁止在内部 `new` 或 `GetIt.I` 全局取。
- App 根部用 `MultiRepositoryProvider` 暴露 Repository；页面用 `BlocProvider(create: ...)` 组装。

```dart
MultiRepositoryProvider(
  providers: [
    RepositoryProvider<WorkOrderRepository>(
      create: (_) => WorkOrderRepositoryImpl(remote: RemoteDataSource(dio)),
    ),
  ],
  child: const App(),
)
```

- 页面级 Bloc 用 `BlocProvider(create:)`，让它随页面销毁；跨页共享的 Bloc 用
  `BlocProvider.value` 并明确由谁 `close()`。

### 2.7 Bloc 层禁止清单

- ❌ `import 'package:flutter/material.dart'`（Bloc 目录里只允许 `foundation` 的 `@immutable`，
  最好连它都不要）
- ❌ `BuildContext`、`Navigator`、`ScaffoldMessenger`、`showDialog`
- ❌ 中文/英文文案字面量
- ❌ `print` / `debugPrint`（要日志用 `dart:developer` 的 `log`）
- ❌ 直接 `http.get` / 直接读数据库（必须经 Repository）
- ❌ `Timer` / `StreamSubscription` 不取消（`close()` 里必须释放）
- ❌ 记录 PII 或用字符串拼接日志（见 [logging.md](logging.md) §7.5）
- ❌ Bloc 之间互相注入或监听（见 §2.9）

### 2.8 官方 lint：`bloc_lint` 必装

bloc 官方提供 lint 规则集。项目根目录的 `analysis_options.yaml` 必须包含：

```yaml
include:
  - package:flutter_lints/flutter.yaml
  - package:bloc_lint/recommended.yaml
```

安装与运行：

```bash
dart pub add --dev bloc_lint
dart pub global activate bloc_tools
bloc lint .
```

> `bloc lint` 与 `flutter analyze` 是**两套独立检查**（前者是 bloc 自带 linter，不走 dart
> analyzer），CI 里两条都要跑。

官方 recommended 规则集（5 条，全部启用）：

| 规则 | 作用 | 对应本规范 |
|---|---|---|
| `avoid_flutter_imports` | Bloc/Cubit 文件不许 import Flutter | §2.7 第一条 |
| `avoid_public_bloc_methods` | Bloc 除 `add` / `close` 外不暴露 public 方法 | 业务动作只能走 event |
| `avoid_public_fields` | 不暴露 public 可变字段 | state 必须不可变 |
| `prefer_file_naming_conventions` | `xxx_bloc.dart` / `xxx_event.dart` / `xxx_state.dart` | [architecture.md](architecture.md) §1.1 |
| `prefer_void_public_cubit_methods` | Cubit 的 public 方法返回 `void` | 结果通过 state 拿 |

> `avoid_build_context_extensions` 和 `prefer_build_context_extensions` 是**互斥的可选规则**，
> 不在 recommended 里。本项目两条都不启用：`context.read` / `context.watch` 保留（可读性），
> `context.l10n` 与 bloc 无关，不受影响。

### 2.9 Bloc 之间禁止互相依赖

bloc 官方架构文档明确要求：**任何 bloc 都不应该知道另一个 bloc**。
「监听另一个 bloc 的 stream 再 `add` 事件」是被点名的反面写法（tight coupling）。

需要协作时只有两条官方路径：

1. **上移到 Presentation**：`BlocListener` 监听 A，在回调里给 B `add` 事件。
2. **下移到 Domain**：两个 bloc 注入同一个 Repository，Repository 暴露 `Stream`，
   各自订阅数据变化（reactive repository）。

本项目补充：跨 feature 的编排放 `app/` 层（[architecture.md](architecture.md) §1.2），
不要在一个 feature 的 Bloc 里直接 import 另一个 feature 的 Bloc。

### 2.10 事件并发模式（EventTransformer）

`bloc_concurrency` 提供四种现成模式，用 `on<Event>(..., transformer: ...)` 指定：

| 模式 | 行为 | 用在哪 | 反例 |
|---|---|---|---|
| `concurrent()`（默认） | 所有事件并行处理 | 互不影响的独立事件 | 登录按钮（会重复提交） |
| `sequential()` | 排队，一个接一个，顺序不丢 | 工单状态流转、必须按顺序执行的动作 | 搜索框（会积压） |
| `droppable()` | 处理中丢弃新事件 | 按钮：登录、提交、刷新、接单/完工 | 搜索框（用户输入会被吞） |
| `restartable()` | 取消上一个，只处理最新 | 搜索、筛选、自动补全 | 支付/提交（会取消进行中的请求） |

`debounce()` 不在 `bloc_concurrency` 里，需要自己写 transformer（或用 `stream_transform`）：

```dart
EventTransformer<T> debounce<T>(Duration duration) {
  return (events, mapper) =>
      events.debounceTime(duration).flatMap(mapper);
}

on<WorkOrderSearchChanged>(
  _onSearchChanged,
  transformer: debounce(const Duration(milliseconds: 300)),
);
```

**选择规则（按顺序问）：**

1. 这个事件会写服务端 / 不能重复执行？→ `droppable()`（按钮）或 `sequential()`（有顺序）。
2. 这个事件是高频输入，只关心最后一次？→ `restartable()` 或 `debounce()`。
3. 以上都不是 → 默认 `concurrent()`。

**三个坑：**

- **transformer 按事件类型注册**：`droppable()` 只挡同一事件类型的并发；不同事件类型仍会并行。
  需要跨事件串行时，合并成一个事件或加显式互斥。
- **`droppable()` 不是防抖**：它不延迟第一次执行，只在处理中丢弃后续事件。
  按钮连点用它；输入框用 `debounce`。
- **UI 禁用 + transformer 是两层**：按钮 `onPressed: null` 是体验层，`droppable()` 是逻辑层，
  两者都要有。

**测试要求**：每个重要事件至少一条「连续 `add` 两次，只产生一组状态」的用例：

```dart
blocTest<AuthBloc, AuthState>(
  'should drop duplicate login events',
  build: () => AuthBloc(login: login),
  act: (bloc) => bloc
    ..add(const AuthLoginSubmitted(account: 'mm', password: '123456'))
    ..add(const AuthLoginSubmitted(account: 'mm', password: '123456')),
  expect: () => [isA<AuthSubmitting>(), isA<AuthAuthenticated>()],
);
```
