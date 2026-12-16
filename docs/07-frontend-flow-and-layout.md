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
`/job/:id` 整棵子树是**顶级路由**（与 shell 平级、天然根 navigator）——深层页
全屏覆盖、不带底部 tab（返回仍 `context.pop()` 回主頁）。
⚠️ 不要把 `job/:id` 嵌回 shell 分支再加 `parentNavigatorKey`：go_router 17.x 下
该结构的子路由 `context.push` 会被静默吞掉（location 不变、无异常）。
`extra` 传 `Job` / `String` 对象引用。

| PRD | 页面 | 路由 | Bloc/Cubit | 主要文件 | 状态 |
|-----|------|------|-----------|---------|------|
| P01-03 | 登录 / 会话失效 | `/login`、`/session-expired?reason=` | `AuthBloc`（全局） | `features/auth/views/login_{page,view}.dart`、`session_expired_page.dart` | ✅ 双按钮，主操作=电邮 OTP |
| P01b | 電郵 OTP 独立页 | `/login/otp` | `OtpLoginCubit`（页面级）+ `AuthBloc` | `features/auth/views/otp_login_{page,view}.dart`、`otp_login_form.dart`、`bloc/otp_login_{cubit,state}.dart` | ✅ mock：员工编号补零查 mn_staff.email |
| P04 | 今日 Call 清单 | `/` | `TodayJobsBloc`（全局） | `today_jobs/views/*`、`widgets/job_card.dart` | ✅ 5 色卡片+统计+同步 |
| P05 | 工單詳情 | `/job/:id` | `JobDetailBloc` | `job_detail/views/*` | ✅ depart/cancelDepart + 1h 冲突 |
| P06 | 到場確認（地图+100m） | `/job/:id/arrive` | `ArrivalBloc` + `GeofenceCubit` | `arrival/views/*`、`shared/map/shop_map_view.dart` | ✅ Google 通道；AMap 占位；debug 模拟到店 |
| P07 | 店舖硬件列表 | `/job/:id/shop` | `ShopHardwareBloc` | `shop/views/shop_page.dart` | ✅ |
| P08 | SN 扫码查记录 | `/job/:id/shop/sn` | `SnSearchBloc` | `shop/views/sn_search_page.dart` | ✅ 扫码+手动 |
| P09 | 維修單唯读详情 | `/job/:id/shop/record/:recordId` | `RecordDetailCubit` | `shop/views/repair_record_page.dart` | ✅ |
| P10 | 零件搜索 | `/job/:id/shop/parts` | `PartsSearchBloc`（debounce） | `shop/views/parts_search_page.dart` | ✅ 最少存量升序 |
| P11 | 店舖維修記錄 | `/job/:id/shop/records` | `ShopRecordsBloc` | `shop/views/shop_records_page.dart` | ✅ SR/RM tab |
| P12 | 維修执行主页 | `/job/:id/repair` | `RepairDraftBloc`（ShellRoute 共享） | `repair/views/repair_page.dart` | ✅ 草稿 autosave |
| P13 | 新增硬件（拍条码） | `/job/:id/repair/add` | `RepairDraftBloc` 复用 | `repair/views/add_hardware_page.dart` | ✅ |
| P14-19 | 硬件维修（相片/问题/借機） | `/job/:id/repair/hw/:hwId` | `RepairDraftBloc` | `repair/views/hardware_work_page.dart` | ✅ 4 类拍照 + 5 问题栏 |
| P20 | 臨時維修工單预览 | `/job/:id/repair/preview` | `RepairDraftBloc` | `signature/views/preview_page.dart` | ✅ |
| P21 | 客戶簽署（100m 复核） | `/job/:id/repair/sign` | `SubmitBloc` + `GeofenceCubit` 复用 | `signature/views/signature_page.dart` | ✅ debug 模拟到店 |
| P22 | 完成卡（回今日清单） | `/` | `TodayJobsBloc` | `job_card.dart` 绿色态 | ✅ |
| P23 | 發送維修單（WhatsApp/Email/QR） | `/job/:id/delivery` | `DeliveryBloc` | `delivery/views/delivery_page.dart` | ✅ 时效 QR + 双通道 |
| P24 | JPG 排版 | （P23 内生成） | — | 后端渲染，App 只触发 | ✅ 前端触发面完成 |
| P25 | 底部工單 tab | `/orders` | `OrdersBloc`（待写） | `orders/views/orders_page.dart` | 🟡 占位 |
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
SnackBar 错误统一 `context.messageForFailure(failure)`（含未识别信封码带原始码兜底，见 `docs/08`）。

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

## 6. 全局共享组件（AppBar 统一挂载）

| 组件 | 文件 | 作用 |
|------|------|------|
| `SettingsMenuButton` | `shared/widgets/settings_menu_button.dart` | ⚙ → 设置下拉（语言三选打勾 + 黑夜模式切换）；**所有深层页** `actions: const [SettingsMenuButton()]`；条目定义 `settingsMenuEntries`、动作分发 `handleSettingsMenuSelection` 供账户菜单复用 |
| `HeaderActions` | `shared/widgets/header_actions.dart` | `LanguageSwitch + ThemeModeButton` 一行；**仅登录页/OTP 页**（未登录态无菜单） |
| `LanguageSwitch` | `shared/widgets/language_switch.dart` | 图标 → 展开「繁/简/EN」胶囊；选中=白底主题色字，未选中=透明底白字（随 `IconTheme`）；走 `LocaleCubit` 持久化 `app.locale` |
| `ThemeModeButton` | `shared/widgets/theme_mode_button.dart` | 普通 ↔ 黑夜二态切换；`ThemeModeCubit` 持久化 `app.theme_mode`（默认 system） |
| `AccountActions` | `shared/widgets/account_actions.dart` | 员工姓名 + ⚙ → 账户菜单（initials 头像/姓名（code）/部门·职位双语名 + 语言 + 主题 + 登出）；**只挂两个主 tab**（今日Call、工單） |
| `AppBackButton` | `shared/widgets/app_back_button.dart` | Material `←`（`Icons.arrow_back`）返回键；**所有深层页** `leading: const AppBackButton()`；根页不挂 |

深色主题：`AppThemeColors.dark` 为真调色板（`gray850/950` 背景、dark 语义面、文字色反转），
新增语义色必须同时补 light/dark 两套。PRD 统一主题：Header `navy800 #0F3557`、
页面背景 `gray50 #F4F7FA`、卡片 `surface #FFFFFF` + `border` 细边 + `Radii.md(12)` 圆角、
主按钮 `blue600 #0D63A5`、次按钮白底蓝框（`OutlinedButtonTheme`）、危险 `red600 #D32F2F`；
登录/OTP 页同为 `colors.background` + 白卡，`HeaderActions` 直接取默认图标色（浅色底深字、深色底白字）。

## 7. 登录双路径与会话

- **统一入口**：`/login`→`LoginPage`——卡内两按钮：**主按钮電郵 OTP**（`FilledButton`→`/login/otp`）、
  次按钮 Microsoft（`OutlinedButton`→`AuthBloc.AuthLoginSubmitted`）；后续可只保留一种方式。
- **電郵 OTP（默认方式）**：`/login/otp`→`OtpLoginPage` 页面级 `OtpLoginCubit`，表单主体为
  共享 `OtpLoginForm`（`otp_login_form.dart`）：
  1. 输入 `mn_staff.code`（`char(7)`，repo 内 `trim().padLeft(7,'0')` 归一化，输入侧 `digitsOnly`+maxLength 7）；
  2. `repo.sendOtp(code)` 按 code 查 mn_staff 行、向其 `email` 发码，返回 `OtpChallenge{staffCode,email,ttlSec,resendAfterSec,devCode}`；
  3. 输 6 位码 → `repo.verifyOtp(code)` → `Session` → `AuthBloc.AuthSessionEstablished(session)` → router redirect。
- **Entra ID（备用分段）**：`AuthBloc.AuthLoginSubmitted`→`repo.signInWithMicrosoft()`。
  - `devCode` 仅 MOCK/联调返回（fake 固定 `246810`，界面黄字显示），真后端为 null。
  - mock 员工表：`0000001`→陳大文、`0000002`→李志明（`fake_auth_repository.dart::_staffByCode`，
    `Staff` 字段与 mn_staff 对齐：`code`/`name1`/`name2`/`dept`/`post`/`email`）。
  - 冷却 `resendAfterSec=60`、有效期 `ttlSec=300` 由 challenge 下发；view 1s 定时器刷新倒计时。
- 两条路径共用 `AuthBloc`；redirect 守卫按 `loc.startsWith('/login')` 判定 auth 页族。

## 8. 平台配置备忘（改代码易漏）

- **AndroidManifest**：`INTERNET`（release 必需）、`ACCESS_FINE/COARSE_LOCATION`（geolocator 围栏）、
  `CAMERA`（维修拍照）、`POST_NOTIFICATIONS`（API 33+ FCM）、`android:label="Seito Licence"`。
- **Info.plist**：`NSLocationWhenInUseUsageDescription`、`NSCameraUsageDescription`、
  `NSPhotoLibraryUsageDescription`（image_picker）、`CFBundleDisplayName=Seito Licence`。
- **图标**：`tool/generate_app_icon.ps1`（.NET System.Drawing，文件须 UTF-8 **带 BOM**）；
  navy `#0F3557` 底 + 白色两行「Seito Licence」；静态图标文字限宽 78%，adaptive 前景限宽 56%（66% 安全区内）。
  改色：脚本 `$bg` + `android/.../values/ic_launcher_background.xml` 两处同步。
- **调试钩子**（`kDebugMode` 包住，release 自动剔除）：到达页/签署页「模擬到店 (debug)」→
  `GeofenceCubit.debugSimulate()`（注入目标点定位并锁死后续真实流），用于无 GPS/不在围栏内时走通 P06/P21。

## 9. 测试布局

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
