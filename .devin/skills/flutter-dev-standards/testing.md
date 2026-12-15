# 测试与 TDD

> 《Flutter 开发规范》分册 · 返回索引：[SKILL.md](SKILL.md)
>
> 本册回答：怎么写测试、TDD 怎么走、回归用例怎么留、覆盖率怎么卡、
> 架构守卫怎么写。

## 6. 测试与 TDD

> 这是工业级项目：**没有测试的业务代码视为未完成**。
> 复杂流程（工单流转、登录、批量提交）一律 TDD：先写失败测试，再写实现。

### 6.1 TDD 工作流（红 → 绿 → 重构）

每个业务改动按四步走，四步放在**同一个 commit** 里：

1. **红**：先写测试，明确期望行为，跑 `flutter test <file>` 确认它**因缺少实现而失败**
   （不是语法错误、不是环境错误）。
2. **绿**：写**最小**实现让测试通过，不做测试没要求的事。
3. **重构**：在测试保持绿色的前提下改结构（提取 UseCase、收敛 Guard、重命名）。
4. **补边界**：把刚发现的边界（空值、重复提交、并发、服务端拒绝）补成测试。

以「给工单加 `rework` 动作」为例：

```dart
// 1) 红：先写期望，此时迁移表里没有这条边，测试失败
test('rework: awaitingCustomerConfirm → repairing', () {
  expect(
    WorkOrderStateMachine.next(
      WorkOrderStatus.awaitingCustomerConfirm,
      WorkOrderAction.rework,
    ),
    WorkOrderStatus.repairing,
  );
});

// 2) 绿：迁移表加一行
WorkOrderStatus.awaitingCustomerConfirm: {
  WorkOrderAction.customerConfirm: WorkOrderStatus.completed,
  WorkOrderAction.rework: WorkOrderStatus.repairing, // ← 新增
  WorkOrderAction.cancel: WorkOrderStatus.cancelled,
},

// 3) 补边界：非法来源必须抛
test('rework 只能从 awaitingCustomerConfirm 发起', () {
  expect(
    () => WorkOrderStateMachine.next(
      WorkOrderStatus.pending,
      WorkOrderAction.rework,
    ),
    throwsA(isA<IllegalWorkOrderTransition>()),
  );
});
```

**禁止**：

- ❌ 先写实现，再补一个「复述实现」的测试（这种测试永远绿，等于没测）。
- ❌ 测试只断言「没抛异常」或只断言类型。
- ❌ 为了让测试通过而改断言（除非需求变了，且注释里写明需求单号）。
- ❌ 把多个行为塞进一个 `test`，失败时不知道哪条挂了。

**例外**（允许后补测试）：纯布局、动画、颜色。业务逻辑没有例外。

### 6.2 测试分层与门禁

| 层 | 必须测什么 | 工具 | 门禁 |
|---|---|---|---|
| Domain 状态机 | 所有 `(状态, 动作)` 组合、终态无出边、Guard 边界 | `test` | 组合 100% 覆盖 |
| Domain UseCase | 成功 / 失败 / 重复调用 / 审计写入 / 时间戳 | `test` + `mocktail` | 行覆盖 ≥ 90% |
| Bloc | 每个事件的 emit 序列、非法迁移、失败分支、防重入 | `bloc_test` | 行覆盖 ≥ 90% |
| Data | DTO 契约解析、错误码映射、重试 | `test` + fake HTTP | 行覆盖 ≥ 80% |
| Widget | View 渲染、回调、l10n | `flutter_test` | 关键页面必须有 |
| 回归 | 每个 bug 的复现用例 | `test` | 只增不删 |

### 6.3 Bloc 测试模板

```dart
blocTest<WorkOrderBloc, WorkOrderState>(
  'should emit submitting then accepted when accept succeeds',
  build: () => WorkOrderBloc(
    loadWorkOrder: LoadWorkOrder(fakeRepo),
    advanceWorkOrder: AdvanceWorkOrder(fakeRepo),
  ),
  seed: () => WorkOrderLoadSuccess(order: pendingOrder()),
  act: (bloc) => bloc.add(
    const WorkOrderActionRequested(WorkOrderAction.accept),
  ),
  expect: () => [
    isA<WorkOrderLoadSuccess>().having((s) => s.isSubmitting, 'isSubmitting', true),
    isA<WorkOrderLoadSuccess>().having(
      (s) => s.order.status,
      'status',
      WorkOrderStatus.accepted,
    ),
  ],
);

blocTest<WorkOrderBloc, WorkOrderState>(
  'should emit nothing when transition is illegal',
  build: () => WorkOrderBloc(
    loadWorkOrder: LoadWorkOrder(fakeRepo),
    advanceWorkOrder: AdvanceWorkOrder(fakeRepo),
  ),
  seed: () => WorkOrderLoadSuccess(order: completedOrder()),
  act: (bloc) => bloc.add(
    const WorkOrderActionRequested(WorkOrderAction.accept),
  ),
  expect: () => <WorkOrderState>[],
);
```

补充规则：

- `expect` 用 `isA<...>().having(...)` 断言**关键字段**，不要只断言类型。
- 每个 `on<Event>` 至少三条用例：**成功 / 业务失败 / 非法或边界**。
- 防重入要专门测：连续 `add` 两次，第二次不应产生额外 emit。

### 6.4 回归测试（硬性）

目录 `test/regression/`，文件名 `BUG-<单号>_<slug>_test.dart`，文件头注释写清因果：

```dart
// BUG-2317：客户确认后点「返工」，工单卡在 awaitingCustomerConfirm
// 现象：按钮可点，但状态不变，日志里没有迁移记录
// 根因：Guard 未放行 rework，Bloc 静默 return
// 修复：a1b2c3d
```

规则：

- **修 bug 前先写复现测试**（红），再修（绿），测试与修复同一个 commit。
- 回归测试**永不删除**。需求变更导致行为变化时，改名 + 注释需求单号。
- 每个回归测试必须能在修复前**稳定失败**；PR 里贴「修复前红 / 修复后绿」两次输出。
- 线上事故（P0/P1）必须同时补：回归测试 + 监控日志（见 [logging.md](logging.md)）。

### 6.5 覆盖率门禁

```bash
flutter test --coverage
lcov --summary coverage/lcov.info --fail-under-lines 85   # 需安装 lcov
```

- Domain + Bloc 行覆盖 ≥ 90%，整体 ≥ 85%，低于阈值 CI 直接失败。
- 新增代码建议 diff coverage ≥ 90%（CI 插件统计）。
- **覆盖率不是目标**：关键分支（每个 action 的 can / guard 组合）必须显式断言，
  不靠数字兜底。

> Dart 的 `flutter test --coverage` 产出的是**行覆盖**，没有分支覆盖。
> 分支严谨性靠 §6.2 的「组合穷举」保证，不要用行覆盖率冒充分支覆盖。

### 6.6 确定性测试

- Domain / Bloc 禁止直接调 `DateTime.now()` / `Random()` / `Uuid()`，必须注入
  `Clock` / `IdGenerator`。
- 异步测试禁止 `await Future.delayed(...)` 碰运气；用 `fakeAsync` 或 `blocTest(wait:)`。
- 网络 / DB 一律 fake 或内存实现，单测不连真服务。
- 测试之间不共享可变状态，`setUp` 重建依赖。

```dart
abstract interface class Clock {
  DateTime nowUtc();
}

class FakeClock implements Clock {
  FakeClock(this._now);
  DateTime _now;

  void advance(Duration d) => _now = _now.add(d);

  @override
  DateTime nowUtc() => _now;
}
```

### 6.7 测试数据构造器

禁止复制粘贴大段 fixture：

```dart
WorkOrder workOrder({
  String id = 'WO-0001',
  WorkOrderStatus status = WorkOrderStatus.pending,
  String? assigneeId,
  List<WorkOrderPhoto> photos = const [],
}) =>
    WorkOrder(
      id: id,
      status: status,
      assigneeId: assigneeId,
      photos: photos,
      // 其余字段给合法默认值
    );
```

- 默认值必须**合法**，用例只覆盖关心的字段。
- 构造器放 `test/support/factories/`，跨 feature 复用。
- 需要非法数据时显式传参，不要改默认值。

### 6.8 契约测试（DTO）

- 用**真实响应录制**的 JSON fixture 放 `test/fixtures/`。
- `fromJson` 必须能解析 fixture；字段缺失 / 类型错误要有明确异常。
- 服务端**加字段**不应导致崩溃（未知字段忽略）；**删字段**必须让契约测试失败。

### 6.9 测试命名与结构

- 命名 `should <行为> when <条件>`（或统一中文），一个测试只断言一个行为。
- 结构固定：准备（build / seed）→ 执行（act）→ 断言（expect）。
- 测试文件路径镜像 `lib/`：`lib/a/b.dart` → `test/a/b_test.dart`。

### 6.10 CI 顺序

```bash
flutter gen-l10n
flutter analyze --fatal-warnings
bloc lint .
flutter test --coverage
lcov --summary coverage/lcov.info --fail-under-lines 85
flutter test test/architecture
```

---

## 8. 可执行的守卫

规范靠人记不住，能写成测试的就写成测试：

```dart
// test/architecture/layer_dependency_test.dart
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('domain 层不依赖 Flutter / data / presentation', () {
    final features = Directory('lib/features');
    if (!features.existsSync()) return; // 还没建目录时跳过

    final sep = Platform.pathSeparator;
    final offenders = features
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.contains('${sep}domain$sep'))
        .where((f) => f.path.endsWith('.dart'))
        .where((f) {
          final src = f.readAsStringSync();
          return src.contains('package:flutter/') ||
              src.contains('${sep}data$sep') ||
              src.contains('${sep}presentation$sep');
        })
        .map((f) => f.path)
        .toList();

    expect(offenders, isEmpty, reason: '这些 domain 文件越界了：$offenders');
  });
}
```

其它可以加的守卫：

- 扫描 `lib/features/**/views/**` 与 `lib/features/**/widgets/**`，禁止出现 `import '.../data/`。
- 扫描 `lib/**` 的中文字面量（`RegExp(r'[\u4e00-\u9fa5]')`），白名单只留 `//` 注释。
- CI 里跑 `flutter gen-l10n`，检查 `build/untranslated.json` 为空。
