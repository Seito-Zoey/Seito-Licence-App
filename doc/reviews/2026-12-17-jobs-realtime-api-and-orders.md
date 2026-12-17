# 代码审查报告

- **日期**: 2026-12-17 10:17（复查更新：同日修复后复验）
- **审查者**: Cascade (AI)
- **结论**: 通过（复查后；剩余 #3/#4 为 release 前必须移除的 debug 联调辅助，不阻塞合入）
- **风险等级**: 低（修复后复验）
- **修复状态**: ⚠️ 建议修改 10 项中 8 项已修复并验证；剩余 #3/#4 为有意保留的 debug 联调辅助（release 前必须移除，见总结）

## 变更文件

共 110 个文件（+5802 / -1131），按域分组：

- **基础设施**: `lib/shared/network/api_client.dart`、`api_exception.dart`、`api_config.dart`、`job_event_gateway.dart`（新增 Socket.IO 事件源）；`lib/shared/error/failure.dart`、`failure_l10n.dart`（新增 offline/timeout/forbidden/rateLimited 等错误码）；`app_bloc_observer.dart`、`app_logger.dart`、`failure_snack_bar.dart`、`dashed_border_card.dart`、`app_back_button.dart`、`google_shop_map.dart`
- **装配**: `lib/main.dart`、`lib/app/{app,di,router}.dart`
- **today_jobs**: `bloc/*`、`data/repositories/api_jobs_repository.dart`（新增，替换已删除的 `http_jobs_repository.dart`）、`domain/entities/job.dart`、`views/*`、`widgets/job_card.dart`
- **arrival**: `bloc/arrival_bloc.dart`、`data/{dev_fixed_position_source,geolocator_position_source}.dart`、`domain/repositories/position_source.dart`、`views/arrival_view.dart`
- **orders（新增 P25/P26）**: `bloc/orders_cubit.dart`、`data/repositories/fake_orders_repository.dart`、`domain/{entities/repair_sheet,repositories/orders_repository}.dart`、`views/{orders_page,order_sheet_page}.dart`
- **repair**: `bloc/repair_draft_{bloc,event}.dart`、`domain/entities/{draft_hardware,draft_photo,repair_draft,special_fee}.dart`、`views/{add_hardware_page,hardware_work_page,repair_page}.dart`、`widgets/*`
- **shop**: `bloc/*`、`data/repositories/api_shop_repository.dart`（新增）、`data/stores/in_memory_completed_records_store.dart`（新增）、`domain/*`、`views/*`、`widgets/hardware_card.dart`
- **signature / sync / delivery / auth / job_detail / notifications**: 对应 bloc 与 views
- **平台**: `android/app/src/main/AndroidManifest.xml`、`ios/`（Podfile、Podfile.lock、pbxproj、AppDelegate.swift、Info.plist、xcconfig，首次接入 CocoaPods，deployment target 13→15）
- **l10n**: `lib/l10n/*.arb` 与 `lib/l10n/generated/*`（新增约 60 个文案键）
- **文档/规范**: `docs/03-api-contract.md`（错误码扩充 + CloudEvents 1.0 推送格式）、`.devin/skills/flutter-dev-standards/SKILL.md`
- **测试**: 新增 9 个测试文件（api_jobs_repository、api_shop_repository、notifications_cubit、api_client 错误映射、app_bloc_observer、failure_snack_bar、router_back、today_jobs 过滤/自动刷新/同步失败），修改 4 个

## 变更概述

本次是一次大规模功能合入，核心四件事：

1. **接入真实后端**：`ApiJobsRepository`（GET /jobs/today + PATCH staff-status/status）替换 `HttpJobsRepository`，`/sync/batch`（已 501 停用）改为 outbox 逐条打端点；`ApiShopRepository` 接 `/shops/{code}/hardware` 与 `/parts`；新增 `JobEventGateway`（Socket.IO `/ws`，CloudEvents 1.0 信封）驱动事件刷新（300ms 防抖 + 乐观状态更新 + 断线重连补拉）。
2. **通知与错误体系**：`NotificationsCubit` 消费 job.* 事件并按 assigneeId/列表成员关系过滤归属；`ApiClient` 信封错误码细化映射到新增 FailureCode；`showFailureSnackBar` 统一失败提示；`AppBlocObserver` 全局兜底记录漏网异常。
3. **P25/P26 工单 tab**：`OrdersCubit` + `FakeOrdersRepository`（10 张 SR 种子单）+ `OrderSheetPage` 唯读详情；delivery 页增加「發送以往維修單」补发入口；签署提交后本地落成 RepairRecord 供 P08/P09/P11 查询（服务端 records 端点未上线前的过渡）。
4. **维修流 PRD 对齐与联调辅助**：P14 Seito 借机对话、P16 相片模态、P17 備註卡（新 PhotoCategory.note + note 字段）、P19 「借機或零件」tab 改版、P21 签署三必填、P12 送貨單號碼；debug 联调辅助（kDebugMode 围栏放行、`DevFixedPositionSource`、列表页两段式取位算距离）。

验证结果：`flutter analyze` 零告警；`flutter test` 163 通过 / 1 跳过（复查后）；import 大小写检查无不一致。

## 审查详情

### 🚨 严重问题（必须修复）

无。

### ⚠️ 建议修改（强烈建议）

| # | 文件 | 行号 | 问题描述 | 建议修复方式 | 状态 |
|---|------|------|----------|-------------|------|
| 1 | android/app/src/main/AndroidManifest.xml | L19 | `usesCleartextTraffic="true"` 全局放行了明文 HTTP，虽有 TODO(security) 注释，但合入后主分支所有构建（含 release）都带该配置 | 上线前必须删除并改 HTTPS；建议改用 `networkSecurityConfig` 按域名白名单（仅 10.0.2.2/局域网域）收窄暴露面 | ✅ 已修复：新增 `res/xml/network_security_config.xml`，仅放行 `192.168.9.59`/`10.0.2.2`/localhost；manifest 改引用该配置 |
| 2 | ios/Runner/Info.plist | L78 | `NSAllowsArbitraryLoads=true` 同上，iOS 全局明文放行 | 上线前必须删除；建议改用 `NSExceptionDomains` 仅放行开发域名 | ✅ 已修复：改为 `NSAllowsLocalNetworking`（仅 localhost/局域网豁免；dev API 为 IP 字面量本就不受 ATS 约束） |
| 3 | lib/features/arrival/bloc/arrival_bloc.dart | L52 | `kDebugMode` 下围栏外到场放行（二次校验失效），debug 包可虚报到场记录 | 联调结束后删除 kDebugMode 分支恢复拒绝逻辑（TODO 已标）；release 构建确认无此路径 | ⏸ 保留：有意联调辅助，release 前移除（需建 ticket 跟踪） |
| 4 | lib/features/arrival/views/arrival_view.dart | L113, L156, L197-204 | debug 下「確認到達」不限围栏、提供「模擬到店」按钮、无定位时拿店铺坐标兜底提交 lat/lng（0/0 兜底也接受） | 同上，恢复时一并删除；兜底坐标建议仅在 kDebugMode 分支内生效 | ⏸ 保留：同上 |
| 5 | lib/features/today_jobs/data/repositories/api_jobs_repository.dart | L209-230 | `_parseJob` 全部用 `as String?` 硬转型，服务端任一字段类型漂移（如 `maintenanceAt` 给时间戳、`jobId` 给数字）会让 `.map` 抛异常，整页列表解析失败 | `_parseList` 内逐条 try/catch 跳过坏记录并 warn 日志；或对非关键字段用 `'${v}'`/安全转换 | ✅ 已修复：按 API guide JobDetail 规格改用 `_str`/`_num` 容错取值（类型漂移降级为 null）、缺 jobId 记录跳过并 warn；补回 `nameEn`/`clientCode` 兜底；新增解析容错测试 |
| 6 | lib/features/notifications/bloc/notifications_cubit.dart | L87 | `job.reassigned` 事件：`(mine \|\| !forMe)` —— 工单被转派**给**我且不在我列表时（mine=false, forMe=true）判定为 null，新派单收不到提示 | 转派给我应归到 `job.created` 类提示；区分「转出」与「转入」两个方向 | ✅ 已修复：转入→`job.created`、转出→`job.reassigned`、无关→不提示；另修两处实测问题：本机写操作回推的 `job.updated`/`job.completed` 不再提示（`_recentLocalOps` 10s 窗口）、去重改按 CloudEvents `id`/`time`（同单连续编辑不再被误吞） |
| 7 | lib/app/di.dart | L57 | `JobEventGateway()..connect()` 应用启动即连 socket：未登录、无鉴权、服务端全量广播 → 任何设备的任何工单事件都会触发每台客户端列表重拉（仅靠 repo 300ms 防抖兜底） | 登录态建立后再 connect（可挂到 AuthBloc 监听里）；服务端落地按 staffId 分房间投递（代码已有 TODO(push)） | ✅ 已修复：DI 不再启动即连；`app.dart` AuthBloc 监听登录后 `connect()`、登出/会话结束 `disconnect()`，MOCK 仓库不连接（`JobEventSource` 接口新增 `disconnect()`） |
| 8 | lib/features/orders/bloc/orders_cubit.dart | L45 | `catch (_)` 一律映射 `FailureCode.network`，丢掉 ApiException 业务码，与其他 bloc 已统一的 `_failureOf` 模式不一致 | 引入同款 `_failureOf(e)`：ApiException 透传 failure，其余兜底 unknown | ✅ 已修复 |
| 9 | lib/features/sync/bloc/sync_bloc.dart | L157 | 批量逐条发送有部分失败时统一 emit `FailureCode.network`，丢失如 illegalTransition/geofenceReject 的真实原因 | 记录最后失败 error，用 `_failureOf(lastError)` 透出真实 FailureCode | ✅ 已修复 |
| 10 | lib/features/shop/views/parts_search_page.dart | L86-95 | 在 build 内用 IIFE 改写 `_lastParts`/`_visible` 实现「新结果重置分页」，属于 build 期副作用，逻辑能跑但脆弱难读 | 挪到 `BlocListener`（listenWhen 比较 parts identity 后 setState），或把分页状态收进 Bloc | ✅ 已修复：改 `BlocConsumer`，`listenWhen` 按 parts 实例变化重置分页，`_lastParts`/IIFE 移除 |

### 💡 优化建议（可选改进）

| # | 文件 | 行号 | 建议内容 |
|---|------|------|----------|
| 1 | lib/app/app.dart | L43 | 通过 `repo is ApiJobsRepository` + 可变字段 `staffId` 注入登录态，类型耦合且依赖具体实现；建议在 `JobsRepository` 接口声明 staffId setter，或由 repository 直接订阅会话流 |
| 2 | lib/features/repair/views/hardware_work_page.dart | L157 | `bloc.stream.firstWhere(Ready)` 可能抢到并发事件产出的无关 Ready；建议条件加 `s.draft.hardwares` 中目标 hardware 状态过滤，或改由 BlocListener 处理「完成后返回」 |
| 3 | lib/features/notifications/bloc/notifications_cubit.dart | L77-82 | `staffId == null`（MOCK 仓库）时 forMe 恒 true，全量广播的所有他人事件都会提示；MOCK 限定可接受，注意别带进真实联调 |
| 4 | lib/shared/network/api_client.dart | L154 附近 | `DioExceptionType.cancel` 也走 online 判定并映射成 network/offline 用户可见错误；若未来引入取消语义会被误报，可考虑单独忽略/区分 |
| 5 | lib/features/shop/domain/repositories/shop_repository.dart | L7 | 注释仍写 `HttpShopRepository`，实际实现已更名 `ApiShopRepository` |
| 6 | lib/features/shop/data/repositories/api_shop_repository.dart | L34-47 | records 系列方法返回进程内缓存，重启即丢（TODO 已标）；端点上线前需在文档/发布说明中说明该限制 |
| 7 | test/features/today_jobs/today_jobs_filter_test.dart | L106 | `skip: true` 提交了禁用测试；分类筛选恢复显示时记得启用，否则长期成为死测试 |
| 8 | lib/features/repair/views/hardware_work_page.dart | AppBar | leading 返回键 + actions「< 上一頁」双返回入口（PRD 要求可保留），确认两者行为一致均为 pop |
| 9 | lib/features/repair/views/add_hardware_page.dart | L90-108 | Seito 对话用 cancel=收回借機 / confirm=開始維修暫借機，语义与按钮角色颠倒（点"取消位"实际是执行业务动作），仅靠 label 挽读；建议换成两个 action 按钮的非 ConfirmDialogActions 布局或加注释说明 |
| 10 | lib/features/arrival/data/geolocator_position_source.dart | L100-115 | `current()` 的 Android 三段式兜底总耗时可 ~31s，配合外层 90s 超时合理；但 `PositionSourceException('timeout:...')` 把非超时错误也归因 timeout，建议 reason 区分 error 类型 |

## 总结

本次变更新增约 5.8k 行，质量整体较高：API 信封错误码体系、事件驱动刷新（防抖/重连补拉/乐观更新）、9 个新测试文件覆盖关键路径，架构分层与规范一致。

**复查结果（修复后）**：⚠️ 10 项中 8 项已修复——明文 HTTP 已收窄为域名白名单、解析容错与转派归属已对齐 API 契约、socket 改为登录态驱动、错误码统一透传、分页副作用移除；另顺带修复了自操作回推提示与事件去重两个实测问题。剩余 #3/#4（kDebugMode 围栏放行 + 模拟到店/兜底坐标）为有意保留的联调辅助，**必须在 release 构建前移除**；另建议为服务端按 staffId 分房间投递（TODO(push)）建 ticket 跟踪。
