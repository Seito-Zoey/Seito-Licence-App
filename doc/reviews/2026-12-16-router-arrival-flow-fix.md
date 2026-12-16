# 代码审查报告

- **日期**: 2026-12-16 11:05
- **审查者**: Cascade (AI)
- **结论**: 通过
- **风险等级**: 低

## 变更文件

本轮新增变更（累计 60 文件、+2240/−369）：

- `lib/app/router.dart`：`job/:id` 子树改为顶级路由（关键修复）
- `lib/features/arrival/`：确认键常可点 + 原因提示；`ArrivalBloc` 越界改 emit `geofenceReject`；`GeofenceCubit.debugSimulate` 加 `kDebugMode` 守护
- `lib/features/job_detail/views/job_detail_view.dart`：pending 态撤掉「到場確認」直达键（PRD 对齐）
- `lib/features/delivery/views/delivery_page.dart`：`go('/today')` → `go('/')`
- `lib/features/auth/views/otp_login_form.dart`：倒计时定时器懒启动
- `lib/shared/widgets/settings_menu_button.dart`：删 `lang:*` 死分支
- `test/features/arrival/arrival_bloc_test.dart`：断言更新为 geofenceReject
- `docs/07`、`.devin/skills/.../layout.md`：路由结构警告、组件表、港风间距约定

## 变更概述

修复「点击到場確認没反应」的根因：上一轮用 `parentNavigatorKey` 把 `job/:id` 挂在 shell 分支内，实测 go_router 17.5 下该结构**子路由 `context.push` 被静默吞掉**（location 不变、无异常）——最小复现 widget test 已证实。改为把 `job/:id` 整棵子树提为与 shell 平级的**顶级路由**，天然根 navigator 全屏、push/pop 正常。同时按 PRD 3.3/3.4 撤掉 pending 态多余的「到場確認」入口；到场确认键改为常可点、不满足围栏条件时点击弹出具体原因，Bloc 二次校验越界从静默 return 改为 emit `geofenceReject`（有 i18n 文案、有测试断言）。

## 审查详情

### 🚨 严重问题（必须修复）

无。关键修复已用最小复现测试验证前后行为差异（旧结构 push 静默失败 / 新结构正常渲染）。

### ⚠️ 建议修改（强烈建议）

无。

### 💡 优化建议（可选改进）

| # | 文件 | 行号 | 建议内容 |
|---|------|------|----------|
| 1 | `lib/app/router.dart` | 多处 `state.extra as Job` | 直接跳转（无 extra）进深层页会 CastError；可给 `onException`/兜底重定向，防未来深链误用 |
| 2 | `lib/features/arrival/views/arrival_view.dart` | `_FencePanel` | 「確認到達」常可点后与 PRD「>100m 置灰」表述略有出入（当前更优：可点+原因反馈），建议 PRD 注明该实现决策 |
| 3 | `docs/07` §6 组件表 | AppBackButton 行 | 已同步改为 `arrow_back`（本次顺带修正） |

## 总结

路由结构回归已根治并留下防回退注释与文档警告；到场确认链路从"双静默"（禁用键零反馈 + Bloc 静默 return）改为全链路有反馈。flutter analyze 零问题、120/120 测试通过，可以提交。真机建议复测：详情→到場確認→P06 打开→围栏外点按提示→模拟到店→确认到达→进店。
