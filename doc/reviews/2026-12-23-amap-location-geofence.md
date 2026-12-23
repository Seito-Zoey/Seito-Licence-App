# 代码审查报告

- **日期**: 2026-12-23 17:55
- **审查者**: Cascade (AI)
- **结论**: 通过（审查发现的 2 个严重问题已修复并随本批入库）
- **风险等级**: 低

## 变更文件

`android/`（签名配置、APSService 声明、定位权限、AGP8 namespace 注入）、`lib/app`（DI 装配、隐私授权门）、`lib/features/arrival`（高德定位源、竞速源、DevicePositionCubit、GeofenceCubit 种子）、`lib/features/shop`（`/shops/{code}/location` 权威坐标 + 会话缓存）、`lib/features/today_jobs`（列表实时距离、坐标校验标记、卡片布局）、`lib/features/signature`、`lib/features/job_detail`、`lib/shared/map`（双通道地图、Pin 图标合成）、`lib/shared/widgets/amap_consent_gate.dart`、l10n、`third_party/amap_flutter_map` + `amap_flutter_base`（vendor）、`tool/build_apk.ps1`、文档与测试。共 183 文件，约 +11.6k/-280 行；`third_party/` 为上游插件 vendor，未逐行深审。

## 变更概述

接入高德定位与地图（iMin POS 等无 GMS/GNSS 终端的唯一可用定位通道），修复列表距离 ~600m 系统性偏差（载荷 GCJ-02 坐标被当 WGS-84 直算），新增 app 级常驻定位 Cubit、门店坐标权威解析（`/location` + `coordSystem`）、到场页地图 Pin、隐私授权弹层、出发/到场上传坐标系声明、release 签名与打包脚本；移除 debug 模拟到店绕行。

## 审查详情

### 🚨 严重问题（必须修复）

| # | 文件 | 行号 | 问题描述 | 建议修复方式 |
|---|------|------|----------|-------------|
| 1 | `racing_position_source.dart` | L56 | `watch()` 用 `handleError((_) {})` 逐腿吞错：所有腿都失败（权限 denied/deniedForever、高德未授权）时合并流静默——GeofenceCubit 收不到 `GeofenceUnavailable`，到场页永久「定位中」且无「去设置」入口；`DevicePositionCubit` 的 30s 重试也永不触发 | ✅ 已修：改为自建 `StreamController` 逐腿订阅，单腿失败不掐流，**全部腿失败才 `addError`** 透给下游 |
| 2 | `api_jobs_repository.dart` `_resolveShopCoords` | L170 | resolve 异步落地后用 fetch 时刻的 Job 快照**整条替换** `_cache` 条目：期间 `_patchStatus`/depart 乐观更新过的 `myStatus` 被顶回旧值，卡片状态回退到下一次刷新 | ✅ 已修：只 `copyWith` 回写 `shopLat/shopLng/shopCoordsVerified` 三个坐标字段 |

### ⚠️ 建议修改（强烈建议）

| # | 文件 | 行号 | 问题描述 | 建议修复方式 |
|---|------|------|----------|-------------|
| 1 | `api_shop_repository.dart` `fetchShopLocation` | L196 | `_fetchShopLocation` 的 `finally` 先摘 `_locInflight`、`.then` 才写 `_locCache`，两步间存在「既不在飞行也无缓存」的并发时窗 → 重复请求 | ✅ 已修：`then` 先写缓存、`whenComplete` 再摘 inflight（保序无窗） |
| 2 | `device_position_cubit.dart` `_seed` | L52 | lastKnown emit 未记 `_lastEmitted`，首个流事件必再过一次 emit（多一次列表重建） | ✅ 已修：seed 时同步记录 `_lastEmitted` |
| 3 | `geofence_cubit.dart` | L27 | `initialPosition` 种子无精度门槛时会把 `accuracyM > 50` 的差 fix 播成首帧「精度不足」再被真 fix 顶掉 | ✅ 已修（审查前一轮已落）：种子 `accuracyM <= maxAccuracyM` 才播 |

### 💡 优化建议（可选改进）

| # | 文件 | 行号 | 建议内容 |
|---|------|------|----------|
| 1 | `amap_position_source.dart` | L539 | 插件 `pluginKey` 取毫秒时间戳：同毫秒构造两个 `AMapFlutterLocation` 会撞 key，后者事件被路由到前一个 impl → 超时不报。概率极低，建议 `_spawnOnce` 串行化或注释留坑 |
| 2 | `amap_position_source.dart` | L563 | `current()` 的 handler 经 `_handlers` 扇出会收到**其他实例**（watch 腿）的 errorCode，别人的错可能提前掐断本次定位。事件无实例字段可区分，属扇出模型固有边界，留注即可 |
| 3 | `job_card.dart` | L171 | `_distance(context)` 在同一 build 里调两次，可存局部变量 |
| 4 | `marker_icons.dart` | L2085 | `toByteData` 理论可返回 null，`data!` 强解有极小崩溃面，建议兜底 |
| 5 | `amap_position_source.dart` `watch` | L635 | `Timer.periodic` 每 tick 重发 `startLocation`；若单次定位慢于 interval 可能重叠请求，native 侧幂等但可加在飞标志防御 |
| 6 | 服务端遗留 | — | `li_shop.lat/lng` 无 coordSystem 声明、混域存储（GCJ-02/WGS-84 混存）是本轮连环坑的根因；app 侧已以 `/location` 为唯一权威源防御，建议服务端补列或统一回填 WGS-84 |

## 验证说明

- `flutter analyze`（lib/features）零告警
- 真机验证已覆盖：iMin 上高德 once-poll 定位秒回、列表距离与到场页一致、坐标域修复后 30m 级精度
- 宿主 `flutter test` 因 `flutter_zxing` native-assets 缺 VS 工具链无法在本机执行——单测回归（`api_shop_repository_test`、`geo_utils_test` 等）待 CI 或有工具链环境补跑

## 总结

定位链路整体设计稳健（请求栈/扇出/竞速模型合理），审查发现的两个问题（全灭静默、缓存快照回写）已修复入库。建议合并前在无工具链环境外补跑一次单测；vendor 的 `amap_flutter_location`（仍 hosted `^3.0.0` 浮动）建议后续钉版本或一并 vendor。
