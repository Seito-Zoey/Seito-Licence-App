# 代码审查报告

- **日期**: 2026-12-17 17:10
- **审查者**: Devin (AI)
- **结论**: 通过
- **风险等级**: 低

## 变更文件

- docs/auth-proposal.md
- lib/app/app.dart · lib/app/di.dart · lib/app/router.dart
- lib/features/auth/bloc/auth_bloc.dart · auth_event.dart · otp_login_cubit.dart · otp_login_state.dart
- lib/features/auth/data/repositories/api_auth_repository.dart（新增）· fake_auth_repository.dart
- lib/features/auth/data/stores/secure_session_store.dart（新增）
- lib/features/auth/domain/entities/otp_challenge.dart · session.dart · staff.dart
- lib/features/auth/domain/repositories/auth_repository.dart · session_store.dart（新增）
- lib/features/auth/views/login_page.dart · login_view.dart · otp_login_form.dart · otp_login_page.dart · otp_login_view.dart · session_expired_page.dart
- lib/features/job_detail/views/job_detail_view.dart
- lib/features/notifications/bloc/notifications_cubit.dart
- lib/features/shop/views/repair_record_page.dart · widgets/record_tile.dart
- lib/features/signature/views/preview_page.dart
- lib/features/today_jobs/data/repositories/api_jobs_repository.dart · fake_jobs_repository.dart
- lib/features/today_jobs/domain/entities/job.dart · widgets/job_card.dart
- lib/l10n/app_en.arb · app_zh.arb · app_zh_CN.arb · app_zh_TW.arb · generated/*
- lib/shared/error/failure.dart · format/date_time_format.dart（新增）· l10n/failure_l10n.dart
- lib/shared/network/api_client.dart · api_exception.dart · job_event_gateway.dart
- lib/shared/widgets/account_actions.dart
- test/（auth ×4、notifications、today_jobs ×3、error_code 等 9 个测试文件）

## 变更概述

本次变更按 `app-api-guide-new.md` §1.3/§9 落地整套登录会话体系：

1. **OTP 登录全链路**：`ApiAuthRepository`（otp/send + otp/verify + auth/logout）+ `SecureSessionStore`（flutter_secure_storage）+ `OtpLoginCubit` 状态机（含 409200 单设备互踢确认 → force 重试）；
2. **会话失效三条路径分流**：主动登出调 logout 接口；互踢（401101/session.revoked）与自然过期（401102）/token 拒绝（401100）只清本地，不调接口；
3. **登录页默认 OTP + 单屏表单重构**（拆分码下划线输入、内联错误、MS 入口注释下线）；
4. **WS 事件**：`session.revoked` 互踢推送 + `job.reassigned` 按 from/toAssigneeId 归属过滤；
5. **登出清内存缓存**（`ApiJobsRepository.clearLocalState`）+ `createStaff` 建单人字段预留 + `fmtDateTime` 公共时间格式抽取。

测试新增/更新 9 个文件，本地 `flutter analyze` 干净、189+ 测试全过。

## 审查详情

### 🚨 严重问题（必须修复）

无

### ⚠️ 建议修改（强烈建议，均已修复）

| # | 文件 | 行号 | 问题描述 | 建议修复方式 |
|---|------|------|----------|-------------|
| 1 | secure_session_store.dart `_decode` / api_auth_repository.dart `_parseSession` | ~L70 / ~L118 | `staffId` 缺失时分别产生 `code='null'`（插值字面量）/ `code=''` 的会话；注入 `repo.staffId` 后变成 `?staffId=null`/`?staffId=` 的异常过滤参数 | 两处都将 staffId 纳入必填校验（非空 String），缺失返回 null 按解析失败/坏数据处理。**已修复**：`_parseSession` 缺 staffId 返回 null；`_decode` 缺 staffId 返回 null 且 `read()` 统一清坏值（新增回归测试 ×2） |
| 2 | job_event_gateway.dart `dispose` | ~L201 | `dispose()` 不置 `_wantConnect=false`：若 `_open()` 正在 await tokenProvider，await 返回后会继续建 socket——socket 泄漏，且后续事件写入已关闭的 `_events`/`_connection` 抛 `StateError` | dispose 首行 `_wantConnect = false`（`_open` 已有该检查，一行即可堵上）。**已修复** |

### 💡 优化建议（可选改进，1–3 已处理）

| # | 文件 | 行号 | 建议内容 |
|---|------|------|----------|
| 1 | lib/l10n/app_en.arb | otpSend | `"Send OPT"` 疑为 `"Send OTP"` 笔误。**已修复**：英文改回 `Send OTP`，繁简不变 |
| 2 | job_card.dart ~L88 / otp_login_form.dart ~L231 | — | 各残留一行注释掉的 `const SizedBox` 死代码。**已清除** |
| 3 | lib/l10n/app_*.arb | otpCodeLabel/otpStaffCodeLabel | 已无代码引用（PIN 格无 label、浮动 label 已移除）。**已清理**（4 份 ARB + 重新 gen-l10n） |
| 4 | otp_login_view.dart / app_*.arb | onUseMicrosoft / loginUseMicrosoft | 保留：恢复 MS 入口的预留位，有 TODO(microsoft-auth) 注释 |

## 总结

整套认证链路实现与接口文档契约一致（互踢/过期不调 logout、409200 确认流、信封错误码 401103-105 不误判掉线），测试覆盖充分。审查发现的两项防御性边界问题（staffId 缺省校验、gateway dispose 竞态）与三项清理项均已修复并补回归测试，`flutter analyze` 干净。可以提交。
