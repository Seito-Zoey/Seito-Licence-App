# 07 — 前端开发流程与页面布局

本文档回答两个问题：**一个新功能按什么顺序开发**（流程），**每个页面长什么样、挂在哪里**（布局与对照表）。
与 `.devin/skills/flutter-dev-standards` 的关系：本文是「工序 + 页面地图」，skill 分册是「规则细目」，冲突时以 skill 为准。

---

## 1. 功能开发工序（每个 feature 照此走一遍）

以「P05 工單詳情」为例的实际执行顺序，全部完成后才算 Done：

| # | 步骤 | 产出 | 备注 |
|---|------|------|------|
| 1 | 读 PRD 对应页码 + 查 `02-state-machines.md` | 确认动作是否走迁移表、有哪些 Guard | 需要新迁移边时**先改表和穷举测试**，再写功能 |
| 2 | `features/<f>/domain/` | entities（Equatable）、usecases（纯函数）、repositories 接口 | **纯 Dart，禁 Flutter import**；领域规则全部在这一层可单测 |
| 3 | i18n：`lib/l10n/app_{en,zh_CN,zh_TW}.arb` 三语加 key → `flutter gen-l10n` | **ARB 是唯一文案源**（官方 gen-l10n） | key 规范 camelCase；占位符 `{param}` + `@key.placeholders`；app_zh.arb 由 zh_TW 复制 |
| 4 | `features/<f>/data/` | `fake_*_repository.dart`（`// MOCK DATA` 头）或 api/store 实现 | MOCK 命名与文件头是硬规定（mock_marker_test 守卫） |
| 5 | `features/<f>/bloc/` | `*_event.dart` + `*_state.dart` + `*_bloc.dart` | **写服务端/参与状态机 = Bloc + `droppable()`**；纯读取/纯 UI 态 = Cubit（搜索防抖用 `restartable`/debounce） |
| 6 | `features/<f>/views/` | `*_page.dart`（装配 BlocProvider）+ `*_view.dart`（BlocConsumer 画状态） | page 管依赖注入，view 管渲染；副作用（dialog/snackbar）走 `BlocListener` |
| 7 | `features/<f>/widgets/` | 可复用卡片/小部件 | 不进 views，保持无状态 |
| 8 | `lib/app/router.dart` | 挂 GoRoute | 页面间传引用对象用 `state.extra`，标量（id）走 pathParameters |
| 9 | `lib/app/di.dart` | `RepositoryProvider` 挂仓库/服务 | 全局单例仓库在这装配 |
| 10 | `test/features/<f>/` | bloc_test + 纯函数穷举 + widget 测试 | 迁移表改动必须同步穷举表测试 |
| 11 | 验证 | `flutter analyze --fatal-warnings` 干净 + `flutter test` 全绿 | 两个都过才允许合入 |

## 2. 分层与命名速查（违反会被测试/评审打回）

- **views/widgets 只画状态**：不写 `job.status == ...` 的业务判断，不写网络/DB 调用。
- **domain 禁 Flutter import**（entities/usecases/repositories 接口/state_machine 都是纯 Dart）。
- **文案零硬编码**：用户可见文字一律 `context.l10n.<getter>`（强类型）；枚举→文案映射用穷举 switch helper（如 `repair_labels.dart`）。
- **颜色零硬编码**：`Color(0x...)` / `Colors.*` 只允许出现在 `shared/theme/app_palette.dart`；语义色走 `context.appColors`。
- **状态机是唯一裁决**：`JobStateMachine.can/next` 判合法性，非法迁移抛异常 + 记日志；Bloc 不自己判。
- **事件副作用不进树**：弹窗由 `listenWhen` + `BlocListener` 触发 `showDialog`，结果以事件回投 Bloc。
- **草稿先落库**：维修草稿每次变更经 `DraftStore` autosave，UI 与持久化不分离。
- **widget 测试的 l10n**：直接用 `AppLocalizations.localizationsDelegates` + `supportedLocales`（见 `job_card_test.dart` 的 `_wrap`）；gen-l10n delegate 为同步加载，无文件 I/O 时序问题。

## 3. 页面 ↔ 路由 ↔ Bloc ↔ 文件 对照表

路由根：`/`（主頁 tab）、`/orders`（工單 tab）为 StatefulShellRoute 两个 branch；
`/job/:id` 挂在主頁 branch 下。`extra` 传 `Job` / `String` 对象引用。

| PRD | 页面 | 路由 | Bloc/Cubit | 主要文件 | 状态 |
|-----|------|------|-----------|---------|------|
| P01-03 | 登录 / 会话失效 | `/login`、`/session-expired?reason=` | `AuthBloc`（全局，di.dart） | `features/auth/views/login_page.dart` `session_expired_page.dart` | ✅ 骨架（Entra 接 fake） |
| P04 | 今日 Call 清单 | `/` | `TodayJobsBloc`（全局） | `today_jobs/views/*`、`widgets/job_card.dart` | ✅ 5 色卡片+统计+同步 |
| P05 | 工單詳情 | `/job/:id` | `JobDetailBloc` | `job_detail/views/*` | ✅ depart/cancelDepart + 1h 冲突 |
| P06 | 到場確認（地图+100m） | `/job/:id/arrive` | `ArrivalBloc` + `GeofenceCubit` | `arrival/views/*`、`shared/map/shop_map_view.dart` | ✅ Google 通道；AMap 占位 |
| P07 | 店舖硬件列表 | `/job/:id/shop` | `ShopHardwareBloc` | `shop/views/shop_page.dart` | ✅ |
| P08 | SN 扫码查记录 | `/job/:id/shop/sn` | `SnSearchBloc` | `shop/views/sn_search_page.dart` | ✅ 扫码+手动 |
| P09 | 維修單唯读详情 | `/job/:id/shop/record/:recordId` | `RecordDetailCubit` | `shop/views/repair_record_page.dart` | ✅ |
| P10 | 零件搜索 | `/job/:id/shop/parts` | `PartsSearchBloc`（debounce） | `shop/views/parts_search_page.dart` | ✅ 最少存量升序 |
| P11 | 店舖維修記錄 | `/job/:id/shop/records` | `ShopRecordsBloc` | `shop/views/shop_records_page.dart` | ✅ SR/RM tab |
| P12 | 維修执行主页 | `/job/:id/repair`（拟） | `RepairDraftBloc` | `repair/bloc/*`（页面待写） | 🟡 领域+Bloc 完成 |
| P13 | 新增硬件（拍条码） | `/job/:id/repair/add`（拟） | `RepairDraftBloc` 复用 | 待写 | 🔵 |
| P14 | Seito Equipment 处理 | `/job/:id/repair/seito`（拟） | `RepairDraftBloc` | 待写 | 🔵 |
| P15-19 | 硬件维修（相片/问题/借機 3 tab） | `/job/:id/repair/hw/:hwId`（拟） | `RepairDraftBloc` | 待写 | 🔵 |
| P20 | 臨時維修工單预览 | `/job/:id/repair/preview`（拟） | `RepairDraftBloc` | 待写 | 🔵 |
| P21 | 客戶簽署（100m 复核） | `/job/:id/sign`（拟） | `SignatureBloc` + `GeofenceCubit` 复用 | 待写 | 🔵 |
| P22 | 完成卡（回今日清单） | `/` | `TodayJobsBloc` | `job_card.dart` 绿色态 | ✅ |
| P23 | 發送維修單（WhatsApp/Email/QR） | `/job/:id/deliver`（拟） | `DeliveryBloc` | 待写 | 🔵 |
| P24 | JPG 排版 | （P23 内生成） | — | 后端渲染，App 只触发 | 🔵 后端 puppeteer |
| P25 | 底部工單 tab 最近 10 单 | `/orders` | `OrdersBloc`（待写） | `orders/views/orders_page.dart` | 🟡 占位 |
| P26 | 維修單唯读详情 | `/orders/:id`（拟） | 复用 `RecordDetailCubit` 形态 | 待写 | 🔵 |

✅ 已实现 · 🟡 部分 · 🔵 未开始

## 4. 页面布局规范

### 4.1 标准页面骨架（详情/表单类通用）

```
Scaffold
├─ AppBar(title: 工單號碼/页面标题)
└─ SafeArea
   └─ Column
      ├─ [可选] 状态/标签区（如 READ ONLY 標籤，左上）
      ├─ Expanded( ListView / 内容区 )     ← 内容可滚动
      └─ Padding(all: Insets.lg)            ← 底部动作条
         └─ FilledButton(主) / OutlinedButton(次)
```

要点：主按钮永远吸底、宽度撑满（`Column(crossAxisAlignment: stretch)` 或 `SizedBox(width: double.infinity)`）；
busy 时按钮 `onPressed: null` + 18px `CircularProgressIndicator.adaptive(strokeWidth: 2)`。

### 4.2 间距与圆角（`shared/theme/app_tokens.dart`，禁写死数字）

`Insets.xs=4 / sm=8 / md=12 / lg=16 / xl=24`；`Radii.sm=6 / md=12 / pill=999`。
卡片内边距 `Insets.lg`，卡片间距 `Insets.xs`（vertical）。

### 4.3 颜色语义（`context.appColors`，禁 raw 色值）

- `textPrimary/Regular/Secondary` 三级文字
- `info` 主按钮/链接（blue600 #0D63A5）、`infoSurface` 信息底
- `success` 完成/已到達、`warning` 精度不足/预订冲突、`danger` 围栏外/紧急/删除
- 卡片分类色在 `job_category_style.dart`（5 色映射唯一出口）

### 4.4 三态必须齐全

加载（CircularProgressIndicator.adaptive 居中）、空态（一句说明文案）、失败（错误文案 + btn.retry）。
SnackBar 错误统一 `context.messageFor(failure.code)`（FailureL10n 穷举）。

### 4.5 弹窗规范

`AlertDialog`：`title` 一句话动作、`content` 明细、`actions` = `TextButton(取消)` + `FilledButton(确认)`。
冲突/围栏外提示用「说明文案 + 列表行」结构（见 `_ConflictDialog`）。

### 4.6 字体档位（与现有页面一致）

标题 16-18 w700、卡片标题 15 w600、正文 14-15、辅助 13、标签 12、徽章 11 w600。

## 5. 导航与数据回传约定

- 下一页需要整个对象（Job/record）→ `context.push('/path', extra: obj)`；
  页面自身需要重建时用 pathParameters 传 id、页面内再按 id 拉详情。
- 列表 ← 详情的状态回流**不靠返回值**：仓库持有数据源（fake=内存+broadcast，未来=drift watch），
  详情写动作改库 → 列表订阅流自动刷新（已在 fake_jobs_repository 落地）。
- 全局状态（会话、工单列表、PushSource、PositionSource）在 `di.dart` `MultiRepositoryProvider/MultiBlocProvider` 装配；
  页面级 Bloc 在各自 `*_page.dart` 的 `BlocProvider(create:)`。

## 6. 测试布局

```
test/
├── architecture/mock_marker_test.dart   # MOCK 命名守卫
├── theme/color_discipline_test.dart     # 色值守卫
├── shared/geo_utils_test.dart           # 纯函数
└── features/<f>/
    ├── *_state_machine_test.dart        # 迁移表穷举（表外组合一律断言非法）
    ├── *_bloc_test.dart                 # bloc_test + mocktail 仓库
    ├── <usecase>_test.dart              # 纯函数穷举边界
    └── *_card_test.dart                 # widget（MaterialApp + AppLocalizations delegates）
```
