# 代码审查报告

- **日期**: 2026-12-25 18:04（18:20 更新：两条建议项已修复）
- **审查者**: Devin (AI)
- **结论**: 通过
- **风险等级**: 低

## 变更文件

```
lib/features/arrival/data/amap_position_source.dart        |   6 +-
lib/features/arrival/data/geolocator_position_source.dart  |   2 +
lib/features/arrival/views/arrival_page.dart               |  16 +-
lib/features/auth/bloc/auth_bloc.dart                      |  38 ++++
lib/features/auth/views/otp_login_form.dart                | 192 +++++++++++------
lib/features/auth/views/otp_login_view.dart                | 163 ++++++++++-----
lib/features/job_detail/views/job_detail_page.dart         |  19 +-
lib/features/shop/bloc/sn_search_bloc.dart                 |   5 +-
lib/features/shop/data/repositories/api_shop_repository.dart |  13 +-
lib/features/shop/domain/repositories/shop_repository.dart |   5 +-
lib/features/shop/domain/usecases/resolve_job_shop_location.dart |  10 +-
lib/features/shop/widgets/record_tile.dart                 |  37 ++++
lib/features/today_jobs/data/repositories/api_jobs_repository.dart |  81 ++++++--
lib/features/today_jobs/domain/entities/job.dart           |  51 ++++-
lib/features/today_jobs/views/today_jobs_view.dart         | 131 ++++++++++--
lib/features/today_jobs/widgets/job_card.dart              | 131 +++++++++---
lib/features/today_jobs/widgets/stat_pill.dart             |  23 ++-
lib/l10n/app_en.arb                                        |  13 ++
lib/l10n/app_zh.arb                                        |  15 +-
lib/l10n/app_zh_CN.arb                                     |  15 +-
lib/l10n/app_zh_TW.arb                                     |  15 +-
lib/l10n/generated/app_localizations.dart                  |  36 ++++
lib/l10n/generated/app_localizations_en.dart               |  20 ++
lib/l10n/generated/app_localizations_zh.dart               |  66 ++++++-
test/features/auth/auth_bloc_test.dart                    |  34 ++++
test/features/shop/shop_blocs_test.dart                   |   4 +-
test/features/today_jobs/api_jobs_repository_sync_test.dart |  22 ++-
```

共 25 个文件，+835 / -187 行。

## 变更概述

本批变更横跨四个功能块：

1. **OTP 登录页重构**：navy 横幅 + 白卡骑跨布局（整页单滚动容器、卡片 Transform.translate 骑跨界线）；表单按钮层级统一（页内唯一 FilledButton = 底部「驗證/登入」，發送/重發/更改改 OutlinedButton）；送达/错误信息改为语义色条（successSurface/dangerSurface）；PRD 主副标题分工（navy=平台名+定位，卡片=登入方式）。
2. **今日 Call 列表**：固定头部（标题+更新时间+同步键抬出 ListView，下拉不滚动）；同步按钮浅蓝圆角方底 + `_syncFromButton` 区分触发源避免下拉时双重转圈；JobCard 加分类图标/预约提醒（bookingStartInMin）/逾期/已移除 tag、距离导航图标强化；StatPill 选中态改浅底描边。
3. **坐标体系归一**：载荷带 `coordSystem` 声明的门店坐标在 parse 阶段直接归一 WGS-84 并标记 verified（GCJ02→WGS84），P05/P06 页面对 verified 单跳过 `/location` 校验直接渲染；`/location` 只对未声明坐标系的老载荷兜底。
4. **其他**：`Job.shopAddress` 拆为 address1/2/3 语言变体（`shopAddressFor` 按界面语言选用）；`fetchRecordsBySn` 透传 `limit`（SN 查询取 50）；门店记录 RM 远程单标记；`AuthBloc` 增加 expiresAt 到点定时失效（wall-clock 定时器 → AuthSessionInvalidated，与 401102 同一路径）；`submit` 对「服务端未实现 COMPLETED」的拒绝码（400100/403102/501）降级为本地完工，刷新不被顶掉（`_completedCache` pin）。

验证：`dart analyze lib test` 零告警；ARB/生成文件同步；相关单测已随行为变更更新（expiry timer、降级完工、SN limit）。

## 审查详情

### 🚨 严重问题（必须修复）

无

### ⚠️ 建议修改（强烈建议）

两项均已修复（18:20 复查通过）：

| # | 文件 | 原问题 | 修复方式（已落地） |
|---|------|--------|-------------------|
| 1 | api_jobs_repository.dart | `_completedCache` 无差别 pin 所有本地完工单，服务端合法重开后本地仍错误钉成完工 | 新增 `_fallbackCompletedIds`：pin 范围收窄到「降级完工」（服务端未感知）的单；API 完工成功的单重回 OPEN 以服务端为准。已移出 OPEN 的单顺手清 pin 防无界增长；`job.completed` 事件/`_removeJob`/`clearLocalState` 同步清理。新增测试覆盖「API 完工后服务端仍回 OPEN → 以服务端为准」 |
| 2 | amap_position_source.dart / geolocator_position_source.dart / resolve_job_shop_location.dart | 日志落 `lat/lng` 坐标原文，违反 AppLogger 接口「禁记 PII（坐标原文）」规约 | 三处日志坐标统一截断为 3 位小数（~110m）——不再是原文，粒度仍够分辨 GCJ-02/WGS-84 的 ~600m 偏移；`sync_bloc` 中的 lat/lng 为 PATCH 请求体（契约上传）非日志，未动 |

### 💡 优化建议（可选改进）

| # | 文件 | 行号 | 建议内容 |
|---|------|------|----------|
| 1 | sn_search_bloc.dart | L93 | `limit: 50` 魔法数可提为命名常量（如 `_snRecordsLimit`）便于调参 |
| 2 | today_jobs_view.dart | ~L188 | `SizedBox(height: 1)` 字面量间距：建议用现有 Insets 档位或注释说明 1px 的用途 |
| 3 | job_card.dart | ~L70 | `overdue` 判定在 build 用 `DateTime.now()` 且无定时器驱动——卡片不会自动转红，下次刷新/滚动重建才生效（可接受，知悉即可） |
| 4 | otp_login_view.dart | ~L118 | `color:` 按 brightness 三元切换属页面级暗色补丁；若其他页面也需此处理，考虑收敛进 cardTheme |

## 总结

变更质量高：跨文件接口改动（shopAddress 拆分、records limit、StatPill surfaceColor）调用点全部同步，行为变更均有对应测试更新，降级/兜底逻辑注释充分（坐标归一、completed pin、COMPLETED 降级）。首轮审查的两条建议已修复并复查：completed pin 收窄为仅降级完工单（附新测试）、坐标日志统一截断 3 位小数符合 AppLogger PII 规约。可以合并；`TODO(server)` 标记的降级分支在服务端 COMPLETED 上线后记得移除。
