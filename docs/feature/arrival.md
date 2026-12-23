# arrival - 出发/到场与地理围栏（feature/arrival）

> 出发确认（depart）与到场确认（arrive）：100m GPS 围栏校验、
> 定位通道抽象、预订冲突警告。PRD P06；路由 `/job/:id/arrive`、`/job/:id/shop`。
> 契约：`api/app-api-guide 6.md` §6.3。

## 1. 总览

```
detail → 我現在過去 → depart（服务端 PATCH status）
       → /job/:id/arrive → GeofenceCubit watch() 实时距离
         ≤100m → 「我已到場」启用 → 弹窗显示「目前距離店舖 X 米」
              → arrive（PATCH）→ 按钮变灰（再点可取消到場）
              「進入店舖」为次要键 → /job/:id/shop
         >100m → 「目前位於100米範圍外」警告 + 「我已到場」Disabled
detail（pending）→ 到場確認（次按钮，「非強制」直达場）→ 同上 P06；
         确认时 ArrivalBloc 先补 depart 再 arrive（服务端无 PENDING→ON_SITE 边）
门店无坐标（服务端 lat/lng 固定 null）→ 降级模式：不挂 GeofenceCubit、
         无地图/距离判定，「我已到場」常驻可用 → 确认后 Bloc 在 Checking
         态现取定位（lastKnown → current() 5s 封顶），取不到也无坐标到场
         （服务端 lat/lng 可选、只记录不校验），不在按钮前死等定位
```

P06 地图（PRD 3.4）：店舖 Pin + 我的定位点，**不画围栏范围圆圈**。

`PositionSource` 抽象出定位通道，DI 按 dart-define 切换：

| 实现 | 选择条件 | 说明 |
|---|---|---|
| `GeolocatorPositionSource` | 默认 | Fused → LM 网络 → LM GPS 三通道回退（无 GMS 设备后两路；`geo.*` 日志） |
| `DevFixedPositionSource` | `DEV_POS=true` + `DEV_LAT/DEV_LNG` | 注入固定坐标，走通围栏/签署链路 |

## 2. 文件清单

| 层 | 文件 | 职责 |
|---|---|---|
| domain | `domain/repositories/position_source.dart` | `watch() / lastKnown() / current() / openAppSettings() / openLocationSettings()`；`PositionSourceException(reason)`：denied/deniedForever/serviceDisabled/timeout:<cause> |
| domain | `domain/entities/device_position.dart` | 坐标 + 精度 + 时间戳 |
| data | `data/geolocator_position_source.dart` | geolocator 实现：权限流 `_ensurePermission`、多通道回退 |
| data | `data/dev_fixed_position_source.dart` | 开发注入 |
| bloc | `bloc/arrival_{bloc,event,state}.dart` | depart/arrive 编排（写服务端 + 审计 → Bloc） |
| bloc | `bloc/geofence_{cubit,state}.dart` | 距离流：watch → 米数 → 100m 阈值判定 |
| view | `views/*.dart` | 出发确认页、到场页（实时距离 + 围栏提示） |

## 3. 流程·状态机

- GeofenceCubit：`GeofenceLocating → GeofenceLocated(distanceM, withinFence, lowAccuracy) | GeofenceUnavailable(reason)`
- ArrivalBloc：`Ready → Checking(一人一单预检) → Blocked(在途单) | Submitting(写库) → Confirmed | Failure`；
  Checking 与 Submitting 分态（对齐 JobDetailBloc），UI 可区分校验中/提交中；
  Blocked 弹窗关闭经 `ArrivalBlockedDismissed` 回 Ready
- 距离按 `PositionSource.watch()` 流持续更新；权限/服务错误映射为
  `PositionSourceException` → 引导开设置页（`openAppSettings/openLocationSettings`）
- arrive 提交时**再做一次** `current()` 校验（不只看流态）——防停在边缘值提交

## 4. 校验与规则

| 项 | 规则 | 位置 |
|---|---|---|
| 一人一单 | arrive 前实时 `fetchTodayJobs` + `findActiveJobs`，名下有在途单 → **阻断**弹窗（`ArrivalBlocked`，可跳在途单详情） | ArrivalBloc + `today_jobs/domain/usecases/active_jobs.dart` |
| 围栏阈值 | ≤100m 且 accuracyM ≤50m（与 P21 签署同一标准）；超距/精度不足/定位中 → 「我已到場」Disabled（PRD 3.4） | GeofenceCubit + _FencePanel |
| 到场后按钮 | 同一「我已到場」键变灰（surfaceMuted），再点 = `ArrivalCancelRequested` 取消到場；「進入店舖」次要键 | _FencePanel |
| 服务端围栏 | `GEOFENCE_ENABLED` 控制，默认关（>100m 也放行）；开时 `403101` | 服务端 |
| 权限拒绝 | denied → 提示开权限；deniedForever/serviceDisabled → 跳设置页 | GeolocatorPositionSource |
| 超时回退 | Fused 超时 → LM network → LM GPS（无 GMS 终端最后一路也可能超时） | `current()` 尝试链 |

|| 门店无坐标 | 服务端 lat/lng 固定 null（§7.2）→ 跳过围栏判定（`_onConfirm` 不算距离）；到场定位 Bloc 现取（lastKnown→current 5s 封顶），取不到也无坐标到场 | ArrivalBloc + `_buildNoFence` |
|| 失败重试 | `ArrivalFailure` 后按钮保持可用（Ready/Failure 都可点确认） | `_FencePanel` + `_buildNoFence` |

### 错误码 → App 行为

| 码 | HTTP | 含义 | App 行为 |
|---|---|---|---|
| `403101` | 403 | 超围栏（服务端开启时） | 提示返回 100m 内重试 |
| `403102` | 403 | 状态不允许 | 刷新 |

## 5. 测试覆盖

| 文件 | 要点 |
|---|---|
| `../features/arrival/*_test.dart` | 围栏判定、通道回退、异常映射 |

## 6. 边界与待办

- **一人一单仅客户端预检**：服务端无此约束——双设备同时操作、后台改派、
  预检→PATCH 的秒级竞态都可绕过；二期应在 `staffStatusPatch` 兜底，
  前端把对应 4xx 映射到同一句「已有進行中的工單」
- **iMin POS GPS 硬件不可用**：`dumpsys location` 显示 GNSS 引擎零产出
  （sv status messages = 0、0 定位报告），且无 GMS 无网络定位——设备级问题，
  代码无法修；用 `DEV_POS` 注入走流程
- **量产方案**：`AmapPositionSource`（高德基站/WiFi 定位，不依赖 GPS 芯片）
  已设计未实现——`PositionSource` 接口无需改；key 走 `AMAP_KEY` dart-define +
  隐私合规调用（`updatePrivacyShow/Agree` 先于 init）。`amap_flutter_location:^3.0.0` 待加
- 位置精度 `accuracyM` 随 arrive 提交落服务端审计
- **门店坐标服务端暂不维护**（lat/lng 固定 null）→ P06 降级为免距离校验
  模式（无地图、按钮常驻、到场记定位）；服务端日后补 geocode 后
  `shopLat/shopLng` 非空即自动恢复围栏模式
- debug 包 `kDebugMode` 绕过围栏判定 + 「模擬到店」按钮（iMin 联调用）；
  release 严格按 PRD Disabled
