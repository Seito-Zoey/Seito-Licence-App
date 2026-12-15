---
name: flutter-dev-standards
description: >-
  seito_licence_app（现场维修服务管理 App）的 Flutter 开发规范入口，只管「怎么写」，不管「做什么」。
  本文件是索引与硬规则速查；详细内容按主题拆在 architecture / bloc / state-machine / ui /
  layout / theme / i18n / testing / logging / commands / comments 十一个分册。
  当用户要新增/修改功能、写 Bloc/Cubit、改工单状态流转、写页面或布局、定尺寸/适配双端、
  定颜色/建主题、写测试或修 bug、加日志/埋点、加文案或多语言、写注释或标记 TODO/MOCK、
  做代码审查、拆分 UI 与业务时，先读本文件，再按索引打开对应分册。
---

# Flutter 开发规范（seito_licence_app）

> 只回答「代码怎么写」。需求、接口协议、UI 视觉不在范围。
> 规则冲突时的优先级：**分层 > 状态机 > Bloc > UI 习惯**。

## 怎么用这套规范

1. 先读本页（总则 + 索引 + 否决项）。
2. 动手前按任务类型打开**一个**分册，不要一次读完：
   - 建目录 / 跨层引用 → [architecture.md](architecture.md)
   - 写或改 Bloc / Cubit → [bloc.md](bloc.md)
   - 改工单流转 → [state-machine.md](state-machine.md)
   - 写页面 / 拆组件 → [ui.md](ui.md)
   - 写布局 / 定尺寸 / 适配双端 → [layout.md](layout.md)
   - 定颜色 / 建主题 / 改设计 token → [theme.md](theme.md)
   - 写注释 / 标记 TODO·MOCK → [comments.md](comments.md)
   - 加文案 / 加语言 → [i18n.md](i18n.md)
   - 写测试 / 修 bug → [testing.md](testing.md)
   - 加日志 / 埋点 → [logging.md](logging.md)

## 分册索引

| 分册 | 内容 | 什么时候读 |
|---|---|---|
| [architecture.md](architecture.md) | 目录结构、依赖方向、feature 边界、层间数据形状 | 新建 feature / 新增目录 / 跨层引用 |
| [bloc.md](bloc.md) | Bloc vs Cubit、Event/State、handler、官方 lint、Bloc 间协作 | 写/改任何 Bloc 或 Cubit |
| [state-machine.md](state-machine.md) | 工单状态、迁移表、Guard、非法迁移、审计留痕 | 改工单流转 / 加状态或动作 |
| [ui.md](ui.md) | Page / View / Widget 分层、UI 禁止项 | 写页面 / 拆组件 |
| [layout.md](layout.md) | 固定 vs 自适应、页面骨架、断点、安全区、双端 | 写布局 / 定尺寸 / 适配 |
| [theme.md](theme.md) | 调色板、语义色、亮暗主题、组件用色、颜色守卫 | 定颜色 / 建主题 / 改 token |
| [i18n.md](i18n.md) | 官方 l10n 配置、ARB、错误码、日期与金额格式化 | 加文案 / 加语言 / 格式化 |
| [testing.md](testing.md) | TDD 红绿、测试分层、回归、覆盖率、架构守卫 | 写测试 / 修 bug / 配 CI |
| [logging.md](logging.md) | 重要事件清单、BlocObserver、PII 红线、日志落地 | 加日志 / 埋点 / 排查 |
| [commands.md](commands.md) | 依赖安装、gen-l10n、analyze、测试、覆盖率、lint | 记不住命令 / 配 CI |
| [comments.md](comments.md) | 文件头、标记词、文档注释、禁止项 | 写注释 / 标记 TODO·MOCK |

## 版本前提

| 包 | 版本 | 用途 |
|---|---|---|
| Flutter SDK | 3.41.2 / Dart 3.11.0（工程 `sdk: ^3.11.0`） | Dart 3 `sealed class` / 模式匹配 |
| `flutter_bloc` | `^9.1.2` | 状态管理 |
| `equatable` | `^3.0.0` | State / Entity 值相等 |
| `bloc_test` | `^10.0.1` | dev，Bloc 单测 |
| `bloc_lint` | 最新 | dev，官方 lint |
| `mocktail` | 最新 | dev，Mock Repository |
| `flutter_localizations` / `intl` | SDK 自带 / `any` | 国际化 |

**Dart ≥ 3.11 是硬门槛**：`url_launcher ^6.3.3` 等依赖本身就要求 `^3.11.0`，
把 `pubspec.yaml` 的 `sdk` 约束降下来救不了 `pub get`（会改报依赖不满足）。
遇到 `requires SDK version ^3.11.0` 一律先确认 `flutter --version` 是不是 3.41.2+，
不要动 `sdk` 约束。

**不引入第三方 FSM 库**（`state_machine`、`dart_fsm`、`fsm2`、`immutable_fsm` 等）。
bloc 本身就是「事件 → 状态」，再叠一层会产生两套状态源。状态机用
[state-machine.md](state-machine.md) 的迁移表自己写：零依赖、纯 Dart、可穷举测试。

### 关于「官方」

- **Flutter 官方不推荐任何具体状态管理库**。官方「Approaches to state management」页面只介绍
  内置方案（`setState` / `ValueNotifier` / `InheritedWidget`），社区方案交给团队按复杂度自选。
  所以「Flutter 官方推荐 bloc」这个说法不成立——**bloc 是社区方案**。
- 但本项目的**分层**符合 Flutter 官方架构指南：UI 层 + Data 层，复杂应用加一个
  **Optional: Domain layer（use-cases）**。状态机与 UseCase 就放在这一层。
- bloc 侧的规则一律以 **bloc 官方文档**为准。

**官方依据**：

- Flutter 架构指南：<https://docs.flutter.dev/app-architecture/guide>
- Flutter 状态管理方案：<https://docs.flutter.dev/data-and-backend/state-mgmt/options>
- bloc 核心概念：<https://bloclibrary.dev/bloc-concepts/>
- bloc 架构：<https://bloclibrary.dev/architecture/>
- bloc 命名规范：<https://bloclibrary.dev/naming-conventions/>
- bloc 测试：<https://bloclibrary.dev/testing/>
- bloc lint：<https://bloclibrary.dev/lint/>
- Flutter 国际化：<https://docs.flutter.dev/ui/accessibility-and-internationalization/internationalization>

## 0. 一句话总则

> **UI 只画状态，Bloc 只做编排，Domain 只做业务，Data 只做 IO；状态流转只有一张表。**

六条推论，所有分册都由它展开：

1. Widget 里不出现业务判断（`if (status == ...)`、算金额、算能不能点）。
2. Bloc 里不出现 `BuildContext` / `Navigator` / `ScaffoldMessenger` / 文案。
3. Domain 里不出现 `package:flutter/*`，也不出现中文。
4. 状态之间能不能走，只由 `WorkOrderStateMachine` 回答。
5. 业务代码先写失败测试再写实现；没有测试的业务逻辑不算完成。
6. 重要事件必须留结构化日志，但日志不记隐私。

## 10. 审查口诀

> Widget 不发请求、不算业务，只画状态；
> Bloc 不碰 context、不写文案，只编排；
> Cubit 只碰 UI，不碰流程；
> Domain 不 import Flutter，只讲业务；
> 状态能不能走，问迁移表，不问你；
> 文案进 ARB，错误传 code；
> 业务先写失败测试，红过再绿；
> 重要事件必留日志，日志不带隐私。

## 一票否决项

看到任意一条直接打回：

1. `domain/` 里出现 `package:flutter/*`。
2. Widget 里出现 `order.status == ...` 这类业务判断。
3. Bloc 里出现 `BuildContext` / `Navigator` / 中文。
4. 用户可见文案是硬编码字符串。
5. 新增状态但迁移表和测试没跟着改。
6. `await` 之后 emit 前没有 `emit.isDone` 判断。
7. 新增业务逻辑没有对应测试，或测试是先写实现后补的「复述型」测试。
8. 修 bug 没有回归用例（`test/regression/BUG-xxx_*_test.dart`）。
9. 状态流转 / 接单 / 取消 / 登录这类重要事件没有日志。
10. 日志里出现客户姓名、电话、地址、Token 等 PII，或用字符串拼接日志。
11. 用 `Cubit` 承载工单流转或其他会写服务端的业务动作。
12. 用 `flutter_screenutil` 或「屏宽 × 系数」做尺寸适配。
13. 重要按钮事件（登录 / 提交 / 刷新 / 状态流转）没有 `droppable()` / `sequential()` 保护。

## 提交前必跑

```bash
flutter gen-l10n
flutter analyze --fatal-warnings
bloc lint .
flutter test
```

完整命令、覆盖率门禁与 CI 顺序见 [commands.md](commands.md) 与
[testing.md](testing.md) §6.10。

## 维护本规范

- **新规则按主题加进对应分册**，不要堆回本页；本页只放总则、索引、否决项。
- 分册内部沿用固定编号（§1 架构、§2 Bloc、§3 状态机、§4 UI / 布局 / 主题、§5 i18n、§6 测试、
  §7 日志、§8 守卫、§9 命令、§10 审查口诀、§11 注释）；§4.1–§4.3 在 [ui.md](ui.md)，
  §4.4–§4.13 在 [layout.md](layout.md)，§4.14–§4.20 在 [theme.md](theme.md)，
  §9 在 [commands.md](commands.md)，§11 在 [comments.md](comments.md)。
  跨分册引用时写「文件 + §号」，例如 `[state-machine.md](state-machine.md) §3.2`。
- 改规则时同步检查：分册索引的「什么时候读」是否还准确、否决项是否要增删。
