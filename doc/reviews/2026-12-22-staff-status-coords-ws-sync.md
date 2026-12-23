# 代码审查报告

- **日期**: 2026-12-22
- **审查者**: Devin (AI)
- **结论**: 通过（#1 已修复复检；其余为建议与待确认项）
- **风险等级**: 低

## 变更文件

```
android/app/build.gradle.kts                       |  4 +-（包名 com.seito.licence.app）
android/.../MainActivity.kt                        | 更名到 licence/app 路径（72% 相似）
ios/Runner.xcodeproj/project.pbxproj               | 12 +-（BUNDLE_ID 同步改名）
docs/02-state-machines.md / 03-api-contract.md / 08-error-code-i18n.md
docs/feature/{arrival,job-detail,shop,today-jobs}.md | 契约同步（~90 行）
lib/app/app.dart / di.dart                         | TodayJobsStarted 移到 AuthAuthenticated
lib/features/arrival/bloc/{arrival_bloc,arrival_event}.dart | 免围栏降级+到场定位现取
lib/features/arrival/views/{arrival_page,arrival_view}.dart | 无坐标降级面板
lib/features/job_detail/bloc/*.dart                | WS 事件订阅+Removed 态+出发带坐标
lib/features/job_detail/views/*.dart               | Removed 阻断弹窗+go('/') 清栈
lib/features/shop/data/.../api_shop_repository.dart | /hardware/{sn}、/shops/{code}/records 远端+本地合并、/parts?modelCode=
lib/features/signature/bloc/submit_bloc.dart       | SubmitFailed 透传真实 Failure
lib/features/sync/bloc/sync_bloc.dart              | depart 带 lat/lng；submit→staff-status COMPLETED
lib/features/today_jobs/.../api_jobs_repository.dart | GET /jobs?status=OPEN、fetchJob、submit 改造
lib/features/today_jobs/domain/.../jobs_repository.dart | 签名：depart/arrive lat,lng 可选；+fetchJob
lib/shared/error/failure.dart / l10n/failure_l10n.dart | remainingAttempts 上抛、notImplemented
lib/shared/network/{api_client,api_exception,job_event_gateway}.dart | 新错误码映射、事件清单对齐 guide §5.3
lib/l10n/*.arb + generated                         | errorOtpInvalidAttempts / arrivalDialogMessageNoCoords / errorNotImplemented
test/（7 个文件）                                   | 新增用例 ~650 行
```

## 变更概述

本次把 App 对齐到新版 API guide（`docs/api/app-api-guide 6.md`）：

1. **端点改名/落地**：`/jobs/today`→`/jobs?status=OPEN&limit=200`（归属改由 token 推导）、`/hardware/by-sn/{sn}`→`/hardware/{sn}`、合用零件 `/models/{code}/parts` 删除改 `/parts?modelCode=`、P11 店铺记录接真实 `/shops/{code}/records?limit=50`（远端+本地已提交合并）、完工由 `PATCH /status` 改为 `staff-status {COMPLETED}`。
2. **坐标预留字段**：depart/arrive 的 PATCH 随本机 lat/lng（取不到降级不带，不阻断）；到场页对「门店无坐标」（服务端 lat/lng 固定 null）新增免围栏降级面板，确认到场时由 Bloc 现取定位（lastKnown→current 5s 封顶）。
3. **WS 事件闭环**：事件清单对齐 guide §5.3（created/updated/reassigned/deleted）；工单详情页订阅事件——updated 静默重拉 `fetchJob`、deleted/转派离我→`JobDetailRemoved`→阻断提示+`go('/')`。
4. **错误码扩充**：401103 剩余次数上抛 UI、403103/404xxx/501000(notImplemented) 等映射补齐；`TodayJobsStarted` 移到 `AuthAuthenticated` 之后派发，根治冷启动 401100。
5. **包名规范化**：`com.seito.seito_licence_app`→`com.seito.licence.app`（Android+iOS 同步）。

## 审查详情

### 🚨 严重问题（必须修复）

无。

### ⚠️ 建议修改（强烈建议）

| # | 文件 | 位置 | 问题描述 | 建议修复方式 |
|---|------|------|----------|-------------|
| 1 | `job_detail_bloc.dart` | `_onDepartConfirmed` L183 | `_positionSource?.current()` **无外层超时**：定位链内部最长 ~30s（参考当日运行日志 geo.current_fail 8/8/15s 连续超时），用户点「確定前往」后 Submitting 最长卡 ~30s 才发 PATCH。`ArrivalBloc._tryPosition` 已有 lastKnown→current 5s 封顶，此处未对齐 | 复用相同策略：`lastKnown()` 先试，再 `current().timeout(5s)`；或直接 `.timeout(const Duration(seconds: 5))` |

**处理结果**：#1 ✅ 已修复——`JobDetailBloc` 新增 `_tryPosition()`（lastKnown→current 5s 封顶，异常降级 null + `job_detail.depart_no_position` 日志），与 `ArrivalBloc` 同策略；`_onDepartConfirmed` 改调它，analyze 干净，既有测试用例语义不受影响。

### 💡 优化建议（可选改进）

| # | 文件 | 位置 | 建议内容 |
|---|------|------|----------|
| 1 | `MainActivity.kt` | L1 | ~~新文件带 UTF-8 BOM~~ ✅ 已剥除并重新入库 |
| 2 | `api_shop_repository.dart` | `fetchShopRecords` | 非 404 的 ApiException 直接 rethrow——断网/500 时本地已提交记录也看不到；离线场景建议 network/server 错误同样降级返回 `local` |
| 3 | `api_shop_repository.dart` | `_recordCache` | FIFO 上限 4 行逻辑在 `fetchRecordsBySn`/`fetchShopRecords` 重复——可抽 `_cacheRecords()` 小函数 |
| 4 | `job_detail_page.dart` | `myStaffId` 闭包 | 视图层 `repo is ApiJobsRepository` 探测具体类取 staffId——分层泄漏；`AuthBloc.session.staff.code` 是更直接的来源（当前 fallback 行为正确，仅风格） |
| 5 | `assets/images/` | 未跟踪 | 仍为 `??`——若是本次功能资源需 `git add`，否则忽略 |
| 6 | `api_config.dart` | 未暂存 | 个人 IP 沿用上次决定不入库——注意 `flutter run --dart-define` 才是正确的本地覆盖方式 |

## 已验证项

- import 路径与 git 文件名大小写检查：**0 不一致、0 缺失**
- `key.properties` 已被 `android/.gitignore:12` 屏蔽（check-ignore 验证），签名配置不含密钥泄露面
- 测试同步：depart/arrive 新签名全部 stub 到位；到场无坐标三态（跳过围栏/现取定位/无定位降级）均有用例；job_detail WS 事件 5 类场景（updated 重拉/deleted/reassigned 归属不清降级重拉/他单过滤）覆盖；submit 走 staff-status 及 403102 拒绝路径覆盖；错误码表测试与新映射一致
- `?` 空值元素语法（`'lat': ?lat`）依赖 Dart ≥3.10，与 pubspec 约束一致且 analyze 通过
- ⚠️ 本机 `flutter test` 仍不可跑（VS BuildTools），新增用例待 CI 执行验证

## 总结

改造方向正确：端点对齐新 guide、事件闭环补齐详情页快照、坐标预留字段降级策略合理。审查发现的出发定位无超时项已对齐 `ArrivalBloc` 策略修复；release 签名配置按用户决定保留在工作区，下一版本随地图定位功能一并提交。其余为可选优化。`api_config.dart` 个人 IP、`.mlkit.bak` 与 `build.gradle.kts` 签名配置继续排除在提交外。
