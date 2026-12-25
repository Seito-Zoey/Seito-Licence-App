# 代码审查报告

- **日期**: 2026-12-25 16:05
- **审查者**: Devin (AI)
- **结论**: 通过
- **风险等级**: 低

## 变更文件

- `lib/shared/widgets/common_app_bar.dart`（新增）
- `.devin/skills/flutter-dev-standards/ui.md`（§4.y 规范）
- 17 个页面/视图调用点：
  - `arrival/views/arrival_view.dart`、`auth/views/otp_login_view.dart`
  - `delivery/views/delivery_page.dart`、`job_detail/views/job_detail_page.dart`、`job_detail/views/job_detail_view.dart`
  - `orders/views/orders_page.dart`、`orders/views/order_sheet_page.dart`
  - `repair/views/add_hardware_page.dart`、`repair/views/hardware_work_page.dart`、`repair/views/repair_page.dart`
  - `shop/views/parts_search_page.dart`、`repair_record_page.dart`、`shop_page.dart`、`shop_records_page.dart`、`sn_search_page.dart`
  - `signature/views/preview_page.dart`、`signature_page.dart`、`today_jobs/views/today_jobs_page.dart`

## 变更概述

抽取全 App 统一头部栏 `CommonAppBar`（navy 底 + 白字，走 `appBarTheme`），
收敛 17 处手抄的 `AppBar` 结构：

- 子页（13 处）：`AppBackButton + title + SettingsMenuButton` → `CommonAppBar(title: ...)` 一行
- 根页（3 处：today_jobs / orders / otp_login）：`showBack: false` + 自定义 actions
- 变体（hardware_work_page）：自定义 actions「< 上一頁」+ `SettingsMenuButton` 收尾
- otp_login_view：顺带删除 `Stack/Positioned` 浮层 hack，`HeaderActions` 收进 AppBar actions

## 审查详情

### 🚨 严重问题（必须修复）

无

### ⚠️ 建议修改（强烈建议）

无

### 💡 优化建议（可选改进）

| # | 文件 | 行号 | 建议内容 |
|---|------|------|----------|
| 1 | common_app_bar.dart | L8 | `title` 定义为 `String` 而非 `Widget`，若未来需要富文本/双行标题需扩 API；当前 17 处调用均为 String，可接受 |
| 2 | hardware_work_page.dart | L59-68 | actions 里「< 上一頁」TextButton 与默认 `AppBackButton` 功能重复（都执行 pop）——为迁移前既有行为，本次保持 1:1 未动，后续可考虑去掉一个 |
| 3 | 迁移后遗留 | - | `app_back_button.dart` / `settings_menu_button.dart` 两个零件仍在（被组件和 hardware_work 自定义 actions 引用），属预期保留，勿误删 |

## 验证记录

- 17 处迁移全部核对：默认形态 13 处、根页 `showBack: false` 3 处、自定义 actions 1 处
- 无 AppBar 属性丢失（全库无 `bottom:`/`elevation`/`centerTitle` 等被丢弃项）
- 无残留 `appBar: AppBar(` 裸写；`app_back_button` import 仅剩组件自身引用
- 期间发生的 PowerShell GBK 编码事故已全量修复：`lib`/`test` 扫 `\uFFFD` 零残留
- `dart analyze lib test`：No issues found
- `app-debug.apk` 构建通过

## 总结

抽取彻底、行为 1:1 保持、规范已同步至 ui.md §4.y，可提交。编码事故造成的中文注释损坏已
全部修复（含 `sn_search_page.dart` 27 行 HEAD 对齐恢复），无后遗症。
