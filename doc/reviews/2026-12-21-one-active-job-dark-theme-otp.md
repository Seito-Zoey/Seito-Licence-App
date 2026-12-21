# 代码审查报告

- **日期**: 2026-12-21 09:05（建议项当日全部闭环后复核）
- **审查者**: Devin (AI)
- **结论**: 通过
- **风险等级**: 低

## 变更文件

89 个文件（+2943 / -854），按主题归类：

- 一人一单 + 到场流程：`today_jobs/domain/usecases/active_jobs.dart`（新）、`job_detail/{bloc,views}/*`、`arrival/{bloc,views}/*`、`shared/widgets/active_jobs_dialog.dart`（新）
- OTP 登录安全与契约对齐：`otp_login_cubit.dart`、`api_auth_repository.dart`、`otp_challenge.dart`、`auth_repository.dart`、`otp_login_{page,form,view}.dart`、`language_file_codec.dart`
- fake 实现下线：`di.dart`、删 `fake_{auth,jobs,shop}_repository.dart`
- 店铺域：`api_shop_repository.dart`（by-sn 真实端点 + `_recordCache`）、`record_tile.dart`、`shop_records_{bloc,page}.dart`、`sn_search_page.dart`、`repair_record.dart`（RecordType 改名 field/remote）
- 深色模式规范版（B+C）：`app_theme_colors.dart`（+`onPrimary`/`gray600`）、`app_theme.dart`（`_darkTextTheme` 字重补偿）、语义迁移 10+ 处
- 网络层：`api_client.dart`/`api_exception.dart`/`failure.dart`（429200 + `retryAfterSec` 透传）、`job_event_gateway.dart`（socketFactory 注入点）
- App 层：`app.dart`（预设 zh-TW + 移除 localeResolutionCallback）、`today_jobs_{page,view}.dart`（AppBar 上提页面层）、`api_config.dart`（默认 IP 变更）
- l10n：4 语言包 + 生成文件（activeJob* / shopRecordsTab* 改名 / otpDevHint 删除）
- 测试：+8 个文件/用例块（active_jobs、job_detail bloc、arrival bloc、429200、cooldownEndsAt、dark_contrast、job_event_gateway 等）
- 文档：`docs/feature/` 模块文档体系（10 篇 + README + 模板）、`03-api-contract.md` OTP 段重写、`local-dev-setup.md`、02-state-machines 更新

## 变更概述

本次变更是多轮迭代的合批提交，核心四件事：**①「一人一单」客户端预检**（depart/arrive 前 `findActiveJobs` 实时校验，命中即阻断弹窗；pending 直达場由 ArrivalBloc 组合 depart+arrive 两个合法边）；**②OTP 契约全面对齐**（language 参数、429200 重发冷却 retryAfterSec 倒数、cooldownEndsAt 派生 resendAfterSec、验码失败解锁重发）；**③fake 仓库全部移除**，统一接真实接口；**④深色模式规范版**（M3 角色对齐 + border/divider 语义拆分 + 深色小字光晕补偿）。另含店铺 by-sn 真实端点接入、P11 记录卡版式、相机回调布局期 setState 修复、功能模块文档体系建立。

## 审查详情

### 🚨 严重问题（必须修复）

无。

### ⚠️ 建议修改（强烈建议）

| # | 文件 | 行号 | 问题描述 | 建议修复方式 |
|---|------|------|----------|-------------|
| 1 | `job_detail_view.dart` | L110-122 | `forArrival` 无冲突时复用 `_ConfirmDialog`，标题/确认按钮仍是「我現在過去」语境文案；用户点的是「到場確認」，确认后实为导航 P06 而非触发 depart，文案误导 | ✅ 已修复：按 PRD 3.4 改为无冲突直跳 P06 不弹窗；有冲突弹警告窗，确认钮统一「確定前往」（PRD 3.3 不分入口） |
| 2 | `api_shop_repository.dart` | L72-86 | `fetchRecordsBySn` 本地+远端简单拼接 `[...local, ...remote]`；服务端 records 写端点上线后，同一张工单本地占位单号（`SR-{jobNo}`）与远端真 SR 号不一致 → 同一单重复显示 | ✅ 已修复（注释级）：TODO 已补去重约束——去重键不能用 recordNo，需契约回带 jobId 或 sn+jobId 推导，命中弃本地占位；`docs/feature/shop.md` 同步 |
| 3 | `arrival_bloc.dart` `_onConfirm` | ~L72 | `emit(ArrivalSubmitting)` 在「一人一单」预检 `fetchTodayJobs` 之前——若列表请求慢，按钮进入提交态的时间含预检耗时；且 `ArrivalBlocked` 后虽复位 Ready，Submitting 期间 UI 无"校验中"区分 | ✅ 已修复：拆 `ArrivalChecking` 态（对齐 `JobDetailChecking`），预检不再计入 Submitting；Blocked 路径变为 Checking→Blocked |

### 💡 优化建议（可选改进）

| # | 文件 | 行号 | 建议内容 |
|---|------|------|----------|
| 1 | `api_shop_repository.dart` | `_recordCache` | 无界 Map 只增不减；量级小（每 SN ≤5 条）暂可接受，长期可加容量上限或随 SN 查询清理 ✅ 已修复：加 `_recordCacheCap=100` FIFO 逐出 |
| 2 | `active_jobs_dialog.dart` | L60 | 多张在途单时「前往該單」只跳第一张；列表已展示全部，可考虑每条行内可点直达（当前够用，二期再说） |
| 3 | `otp_login_cubit.dart` | `_maxVerifyAttempts=5` | 与服务端 401105 上限是约定一致的魔术数，建议在注释里标注"对齐服务端上限 N"便于服务端调整时同步 ✅ 已修复 |
| 4 | `02-state-machines.md` | 一人一单段落 | 已在文档标注仅客户端预检；建议在 `03-api-contract.md` 的 `staffStatusPatch` 契约处同步预留错误码（如 409102 占用中），避免二期临时造码 |

## 验证

- `flutter analyze`：无 issue
- `flutter test`：**235/235 通过**（含新增 8 组用例：findActiveJobs 穷举、Blocked→Ready 复位、pending 组合 depart+arrive 顺序校验、depart-ok-arrive-fail 落 enRoute、429200 retryAfterSec 透传、cooldownEndsAt 派生、dark 对比度护栏、WS 断开/重连闭环）

## 总结

整体质量高：状态机迁移表是唯一裁决点且覆盖新增边，「一人一单」两处入口预检一致且有穷举测试，深色模式按 M3 角色拆分并有对比度测试护栏，文档与代码同步更新（feature 文档已标注服务端兜底边界）。审查后的建议 1/2/3 及优化项 1/3 均已落地并经 `flutter test` 235/235 复核，结论由「有条件通过」转为「通过」；剩余 ActiveJobsDialog 行内直达（优化 2）、契约预留 409102（优化 4）为可选改进，列为二期事项。
