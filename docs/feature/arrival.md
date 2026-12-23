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
页面打开（P05/P06）→ ResolveJobShopLocation 先调
         GET /shops/{shopCode}/location 补坐标（§7.2.1，服务端缓存 geocode，
         带 coordSystem 声明）。载荷 shop.lat/lng 坐标系不可信（mainland
         门店在服务端存 GCJ-02，曾被当 WGS-84 二次偏移 ~600m），仅作兜底
         → 建 Bloc；GCJ-02 在数据层转回 WGS-84 进围栏判定
门店无坐标（无地址/geocode 失败/3s 超时/404107）→ 降级模式：不挂
         GeofenceCubit、无地图/距离判定，「我已到場」常驻可用 → 确认后
         Bloc 在 Checking 态现取定位（lastKnown → current() 5s 封顶），
         取不到也无坐标到场（服务端 lat/lng 可选、只记录不校验）
```

P06 地图（PRD 3.4）：店舖 Pin + 我的定位点，**不画围栏范围圆圈**。
工程师定位已知时相机一次性 newLatLngBounds（padding 48px）拟合两个点；
定位晚于地图创建到达时在 didUpdateWidget 补拟合——只做一次，不跟用户手势抢相机。

`PositionSource` 抽象出定位通道，DI 按 dart-define 切换：

| 实现 | 选择条件 | 说明 |
|---|---|---|
| `RacingPositionSource` | `AMAP_ANDROID_KEY` 配置时 | Geolocator + 高德并行竞速，谁先回用谁；iMin 上高德秒赢（原生三路全超时） |
| `GeolocatorPositionSource` | 默认（无 AMAP key） | Fused → LM 网络 → LM GPS 三通道回退（无 GMS 设备后两路；`geo.*` 日志） |
| `AmapPositionSource` | 竞速源成员 | 高德基站/WiFi 定位，不吃 GPS 芯片/GMS；GCJ-02→WGS-84 内部回转；需 `AmapPrivacy.agreed` 否则快速失败 |
| `DevFixedPositionSource` | `DEV_POS=true` + `DEV_LAT/DEV_LNG` | 注入固定坐标，走通围栏/签署链路 |

`watch({bool coarse})` 分档：coarse=true 走低频档（Geolocator `medium+100m` Fused
网络定位不拉 GNSS；高德 `locationInterval` 30s）——供首页距离等低频展示；
coarse=false（默认）高精度档，围栏判定用。`AmapPositionSource` 内以「请求栈」
管理多个并发消费方（option 栈顶生效，栈空才 stopLocation）。

app 级常驻定位由 `DevicePositionCubit`（`arrival/bloc/`）托管：lastKnown 秒出值
+ `watch(coarse:true)` 常驻流 + emit 节流（位移<50m 且 <60s 丢弃）+ 出错 30s 重试；
首页 `ensureStarted()` 即用，下拉刷新走 `refresh()` 一次性补 fix。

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

|| 门店坐标来源 | `GET /shops/{code}/location`（§7.2.1）：页面打开时 `ResolveJobShopLocation` 补齐（3s 超时降级），GCJ-02→WGS-84 数据层回转 | `shop/domain/usecases/resolve_job_shop_location.dart` |
|| 上传坐标系 | depart/arrive PATCH（含 sync 重放）随 lat/lng 声明 `coordSystem: 'WGS84'`——服务端围栏对未声明的点默认按 GCJ-02 比对，会差 ~600m | `api_jobs_repository.dart` + `sync_bloc.dart` |
|| 门店无坐标 | geocode 失败/无地址 → 跳过围栏判定（`_onConfirm` 不算距离）；到场定位 Bloc 现取（lastKnown→current 5s 封顶），取不到也无坐标到场 | ArrivalBloc + `_buildNoFence` |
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
- **量产方案已落地**：`AmapPositionSource`（`amap_flutter_location:^3.0.0`，
  基站/WiFi 定位不依赖 GPS 芯片/GMS）+ `RacingPositionSource` 并行竞速；
  key 走 `--dart-define=AMAP_ANDROID_KEY=`，隐私合规由 `AmapPrivacy`
  （SharedPreferences 持久化）+ `AmapConsentGate` 首启弹窗处理；
  GCJ-02 回调在 `_parse` 内回转 WGS-84
- **高德集成四坑（iMin 实测，缺一不可）**：
  1. 插件对定位 SDK 是 `compileOnly`——app `build.gradle.kts` 必须自己
     `implementation("com.amap.api:location:5.6.0")`，否则 `setApiKey`
     即 `NoClassDefFoundError`；
  2. `APSService` 需在 app manifest 显式声明（AAR manifest 合并不带），
     否则 `Unable to start service ... APSService: not found`；
  3. manifest 需 `ACCESS_NETWORK_STATE`/`ACCESS_WIFI_STATE`/
     `CHANGE_WIFI_STATE`/`WAKE_LOCK`（网络定位指纹采集）；
  4. **EventSink 顺序**：native 端 `AMapLocationClientImpl` 在创建时固化
     sink，必须先 `onLocationChanged().listen()`（触发 native `onListen`
     赋 sink）再 `setLocationOption`/`startLocation`——反了则 impl 带
     null sink 出生，所有定位结果被静默丢弃（10s 超时无任何回调）。
  5. **单订阅流**：插件 `onLocationChanged()` 返回非广播
     `StreamController`，只能 `.listen()` 一次；重复调用同步抛
     `StateError`（竞速源会当普通失败吞掉，表现为第二次定位起高德
     腿完全静默）。订阅常驻 + `_handlers` 扇出，current/watch 并发共用。
- **授权弹窗不用 showDialog**：启动期 go_router redirect 重建页面栈会把
  命令式推入的 DialogRoute 清掉（弹窗一闪即失返回 null）；
  `AmapConsentGate` 改为在 Navigator 之上 Stack 叠层，免疫路由重建
- 位置精度 `accuracyM` 随 arrive 提交落服务端审计
- **门店坐标走 `/shops/{code}/location`**（§7.2.1，服务端缓存 geocode）；
  geocode 失败/无地址门店继续走免距离校验降级（无地图、按钮常驻、到场记定位）
- 不在现场的联调用 `--dart-define=DEV_POS=true --dart-define=DEV_LAT/LNG=…`
  注入固定定位（走真实围栏/签署链路）；debug 与 release 围栏判定一致
