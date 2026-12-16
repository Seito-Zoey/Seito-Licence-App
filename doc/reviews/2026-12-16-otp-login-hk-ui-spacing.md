# 代码审查报告

- **日期**: 2026-12-16 10:21
- **审查者**: Cascade (AI)
- **结论**: 通过
- **风险等级**: 低

## 变更文件

57 个文件，+2067 / −263。主要涉及：

- `lib/features/auth/`：OTP 登录全链路（cubit/state/表单/页面/仓储接口与 Fake 实现、Staff 实体重构对齐 mn_staff）
- `lib/shared/widgets/`：新增 `settings_menu_button` / `confirm_dialog_actions` / `bottom_action_bar`；`account_actions`、`app_back_button` 调整
- `lib/app/router.dart`：`/login/otp` 子路由；`job/:id` 经 `parentNavigatorKey` 挂根 navigator（深层页全屏、不带底部 tab）
- `lib/app/home_shell.dart`：自绘底部导航（选中胶囊包图标+文字）
- 13 个深层页 `HeaderActions` → `SettingsMenuButton`；5 处页底按钮 → `BottomActionBar`；8 处确认弹窗 → `ConfirmDialogActions`
- `lib/features/today_jobs/`：日期 i18n、同步图标+确认弹窗、统计胶囊点击筛选
- `lib/l10n/`：4 个 ARB + 生成文件（`themeTitle`/`todayJobsDateFmt`/`listSyncConfirm`/OTP 系列 key）
- 平台配置：Android 权限（定位/相机/通知）、iOS 用途说明
- 文档：`docs/03/04/07` 契约与布局同步、`LIC-supplement.xml`、`layout.md` 港风间距约定

## 变更概述

本次变更包含两条主线：（1）**電郵 OTP 登录**成为默认登录方式——员工编号（char(7) 补零）→ 发码 → 验码 → session，页面级 `OtpLoginCubit` + 共享 `OtpLoginForm`，`/login` 双按钮（電郵主/Microsoft 次）；（2）**港风 UI 统一**——深层页移除底部 tab（根 navigator 全屏覆盖）、页底统一 `BottomActionBar` 白底顶线动作条、确认弹窗统一贴底分栏键、设置菜单（语言短名+底部面板、主题切换）、卡片内距收紧 md(12)、状态胶囊可点筛选。

## 审查详情

### 🚨 严重问题（必须修复）

无（审查中发现的 2 项已在提交前修复并重新暂存）：

- ~~`check_out.txt` 调试产物误暂存~~ → 已 `git rm --cached` 并删除文件
- ~~`delivery_page.dart` `context.go('/today')` 路由不存在会抛异常~~ → 已改为 `context.go('/')`

### ⚠️ 建议修改（强烈建议）

无（以下已在提交前处理）：

- ~~`handleSettingsMenuSelection` 中 `lang:TW/CN/EN` 死分支~~ → 已删
- ~~`GeofenceCubit.debugSimulate` release 下可被误调且屏蔽真实定位~~ → 已加 `kDebugMode` 守护
- ~~`OtpLoginForm` 1s 定时器常驻空转~~ → 改为倒计时激活时才启动、归零自停

### 💡 优化建议（可选改进）

| # | 文件 | 行号 | 建议内容 |
|---|------|------|----------|
| 1 | `lib/app/home_shell.dart` | _NavItem | `GestureDetector` 无触控反馈，可换 `Material`+`InkWell` 获得 ripple |
| 2 | `lib/features/today_jobs/widgets/stat_pill.dart` | StatPill | 同上，可换 `InkWell` |
| 3 | `lib/shared/widgets/settings_menu_button.dart` | SettingsMenuButton | 菜单 `offset:(0,0)` 与 `AccountActions` 的 `(0,8)` 不一致，建议统一 |
| 4 | `lib/l10n/app_zh.arb` | 文末 | 缺换行符（`\ No newline at end of file`） |
| 5 | `lib/features/today_jobs/views/today_jobs_view.dart` | ~101/145 | 两行注释掉的 `SizedBox` 残留，可清理 |

## 总结

OTP 登录链路分层清晰（Cubit 页面级、session 经 `AuthSessionEstablished` 并入全局 AuthBloc）、Staff 实体与 mn_staff 字段对齐并有双语字典投影；港风组件（设置菜单/确认条/动作条）抽到 shared 复用到位。ARB 均为合法 UTF-8 JSON，`devCode` 仅存在于明确标记 MOCK 的 Fake 实现。flutter analyze 零问题、120/120 测试通过，可以提交。后续真机验证建议走一遍：详情页进出（确认底栏消失）、OTP 全流程、深色模式下菜单与胶囊观感。
