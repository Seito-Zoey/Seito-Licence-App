# 01 - 系统架构与技术选型

> 依据：`seito_licence_app_prd_v2.md`（功能）、`rename.txt`（现有架构与文档要求）。
> 本文档是最终选型依据，后续模块文档（02-06）均以此为准。

## 1. 需求前提（已确认）

| # | 确认项 | 结论 |
|---|---|---|
| 1 | 门店地域 | 港澳 + **内地（预留）**，不只用香港维修员 |
| 2 | 离线深度 | **整单可离线完成**，回网后补传 |
| 3 | 平台 | iOS + Android 双端 |
| 4 | 现有后端 | Tomcat 9 / Java 8 / PostgreSQL 14（Azure VM），**无任何 API**，DB 只对办公室 IP 开放 |

## 2. 最终技术栈

| 层 | 选型 | 说明 |
|---|---|---|
| 框架 | Flutter 3.x / Dart 3 | 单代码库双端 |
| 状态管理 | flutter_bloc ^9 + equatable + bloc_concurrency | 事件驱动贴合工单流转；droppable 防重复提交；领域状态机可用迁移表穷举测试 |
| 路由 | go_router | 26 页 + 嵌套流程 + 全局会话失效重定向 |
| 网络 | dio | 拦截器：信封解析 / token 注入 / 401→登出 |
| 模型 | equatable + 手写 DTO | 不引入 codegen，与 Bloc state 一致 |
| i18n | flutter_localizations + ARB | zh-HK / zh-CN / en |
| 本地存储 | **drift**（SQLite） | 工单快照 + 维修草稿 + outbox 队列 |
| 凭证 | flutter_secure_storage | token 落 Keychain/Keystore |
| 登录 | flutter_appauth（OIDC PKCE） | Entra ID，系统浏览器 |
| 地图 | google_maps_flutter + amap_flutter_map | 双通道，见 §6 |
| 定位 | geolocator | 位置流 + 精度，支撑 100m 围栏 |
| 推送 | firebase_messaging + 厂商通道（预留） | 见 §7 |
| 相机/扫码 | image_picker + flutter_zxing(zxing-cpp) + google_mlkit_text_recognition + flutter_image_compress | 拍照四类、扫 SN/Barcode（含反相铭牌）、SN 明文 OCR、上传前压缩 |
| 签名/QR/分享 | signature + qr_flutter + share_plus + url_launcher | P21/P23 |
| 后端 | **NestJS + TypeScript**（Node 22 LTS，新建独立服务） | 与 Tomcat 并存，直连 PG；契约先行可换语言 |
| 测试 | bloc_test + mocktail + bloc_lint + fake_async | TDD，迁移表穷举 |

**不引入**：第三方 FSM 库（迁移表手写）、freezed/codegen 链、GetX、ScreenUtil 类适配。

## 3. 系统拓扑

```
Flutter App (iOS/Android)              Azure VM (Ubuntu)
┌──────────────────┐  HTTPS+Bearer    ┌────────────────────────────┐
│ views   画状态    │◄─── 统一信封 ────►│ licence-mobile-api         │
│ bloc    编排/日志 │                  │ Spring Boot 3 / Java 17    │
│ domain  纯Dart   │                  │ ├ auth: Entra 校验+session │
│  └ 状态机迁移表   │                  │ ├ jobs/shops/parts 查询    │
│ data    IO/drift │                  │ ├ sync: snapshot+batch    │
│  └ outbox 队列   │── 批量补传 ─────►│ │   (opId 幂等)           │
└──────┬───────────┘                  │ ├ 事件→推送派发            │
       │                              │ ├ JPG 渲染/时效 QR 签发    │
       │ FCM / UniPush ◄─────────────│ └ 100m 服务端复核落库      │
       │ socket(前台,可选)            └─────────┬──────────────────┘
       ▼                                        │ JDBC
  drift = 本地事实源                     PostgreSQL 14 (li_*/mn_*)
                                         Tomcat 9（现有，不动）
网络边界：公网只放行 API 443；PostgreSQL 仅 VPC/办公室 IP。
```

## 4. App 分层与目录

```
lib/
├── app/          # app.dart, router.dart(go_router+auth守卫),
│                 # auth_gate.dart, home_shell.dart(主頁/工單tab), di.dart
├── l10n/         # ARB + generated
├── shared/
│   ├── network/  # api_client / envelope / error_codes / logger
│   ├── auth/     # session(secure storage)、device_id、401 处理
│   ├── sync/     # SyncEngine：outbox 出队、快照拉取、冲突处理
│   ├── geo/      # Geofence(haversine+精度)、MapProvider 抽象、GCJ-02 转换
│   ├── theme/    # #0F3557 #F4F7FA #0D63A5 #D32F2F、8-12px 圆角 tokens
│   └── widgets/  # JobCard(5色)、Badge、StatPill、PhotoTile、SignaturePad
└── features/     # 每 feature: bloc/ data(dto,repositories,stores)/
                  #          domain(entities,state_machine,usecases,failures)/
                  #          views/ widgets/
    ├── auth/            # P01-03 登录/单设备互踢/02:00失效
    ├── today_jobs/      # P04 今日Call 5色卡片+统计+同步+离线角标
    ├── job_detail/      # P05 详情 + 我現在過去 + 1h预订冲突警告
    ├── arrival/         # P06 地图 + 100m围栏(离线照常工作)
    ├── shop/            # P07-11 硬件/SN扫码/维修历史/零件搜索
    ├── repair/          # P12-19 维修执行流（全程可离线）
    ├── signature/       # P20-21 临时单预览 + 客户签署(100m复核)
    ├── delivery/        # P22-24 JPG发送/时效QR/WhatsApp/Email（需在线）
    ├── orders/          # P25-26 底部工單tab + READ ONLY
    └── notifications/   # FCM/UniPush 注册 + 消息→Bloc 分发
```

**依赖规则（一票否决）**：`domain/` 不出现 `package:flutter/*`；Widget 不写业务判断；Bloc 不碰 `BuildContext`/`Navigator`/文案；用户可见文案全进 ARB。

## 5. 离线优先（Offline-first）设计

原则：**写路径的本地事实源在 drift，服务端是最终事实源**。

### 5.1 数据分三类

| 类别 | 策略 |
|---|---|
| 快照数据 | 今日工单、店舖硬件、问题字典（problem set/cause）、零件——登录后/手动同步时整体拉取到 drift，离线可读 |
| 维修草稿 | 相片引用、5 个问题栏、零件/借机、费用——本地 only，每次变更落 drift，跨登出/跨天保留 |
| 待传操作 | 「前往/到場/取消、维修单提交(含签名图)」→ outbox 队列入队，回网 FIFO 上传 |

### 5.2 Outbox 同步协议

- 每个操作生成 `opId`（UUID），写入 outbox 表：`{opId, type, payload(json), clientTs, retryCount, status}`
- `SyncEngine` 监听 `connectivity_plus` + 定时器 → `POST /sync/batch` 按序提交 → 服务端按 `opId` 幂等去重，逐条返回结果
- 相片先行：`POST /photos`（multipart）返回 `photoId`，维修单 payload 引用 id；相片传输失败单独重试，不阻塞整条
- 幂等：服务端所有写接口按 `opId` 去重（已处理直接返回上次结果）；`arrive/enroute` 事件信任 `clientTs` 落库并标记 `offlineReported=true`

### 5.3 冲突规则

- 工单在离线期间被转派/删除：推送或下次快照拉取时标记 `removedByServer`；本地草稿保留可查阅，卡片置灰不可再编辑，提示员工
- 服务端字段（工单号、SR 号）一律服务端生成；客户端永不伪造
- 02:00 会话失效不阻塞本地草稿；补传在下次登录后自动继续

### 5.4 离线 UX

- 顶部常驻同步状态条：`待上传 N 项 / 已同步`
- 围栏纯本地计算（GPS 不需网络），离线时照常到场/签署
- 地图瓦片离线不可用 → 降级为「距离 xx 米 + 方位箭头」文本视图
- delivery 页（发 JPG/QR）必须在线 → 离线时按钮置灰并注明

## 6. 双地图通道

| 区域 | SDK | 坐标系 | 判定来源 |
|---|---|---|---|
| 香港/澳门/海外 | google_maps_flutter | WGS-84 | 门店 `region` 字段（服务端下发，非员工位置） |
| 内地 | amap_flutter_map（高德） | GCJ-02 | 同上 |

- `shared/geo/MapProvider` 抽象：`renderShopMap / distance / marker`，两个实现按 `shop.region` 选择
- 服务端统一存 WGS-84；内地门店前端转 GCJ-02 再上图（`coordtransform` 思路，本地实现不引第三方服务）
- 红线：内地绝不用 Google Maps（无资质无审图号 + 无 GMS 不可用）；WGS-84 不可直接画到高德

## 7. 推送策略

| 场景 | 通道 |
|---|---|
| iOS | APNs（经 FCM） |
| 港澳 Android（有 GMS） | FCM |
| 内地 Android（无 GMS，预留） | 厂商通道聚合（UniPush/个推，二期接入） |
| App 前台 | FCM data / socket（低延迟刷新，可选） |

- `POST /devices/push-token` 上报 `{channel, token, region}`；后端按 channel 分发
- 消息只带 `type + jobId`（不带 PII），App 收到后走数据层刷新；转派消息同时触发系统通知
- 预留原则：一期只接 FCM，`PushGateway` 接口与 channel 字段先定好，内地落地时插 UniPush 实现

## 8. 安全设计

- **认证**：flutter_appauth 走系统浏览器 PKCE 拿 Entra `id_token` → 后端校验（JWKS 签名 + iss + aud + exp）→ 签发自家 `accessToken`（绑定 `deviceId`）+ `refreshToken`
- **单设备**：登录事务内吊销同 staff 其他 device session；旧机请求得 401+`SESSION_REVOKED` → 跳 P02 画面
- **02:00**：session `expiresAt` 签发时即设为次日 02:00（服务端时区 HK），无需 cron；客户端到期进失效页
- **围栏双校验**：客户端实时算距离控按钮（UX）；服务端 `arrive`/`sign` 二次校验 100m 并把 GPS+时间落库审计
- **存储**：token → secure_storage；相片 → app 私有目录；drift 库不含账密
- **日志**：结构化 + traceId；禁记客户姓名/电话/地址/签名/坐标原文（脱敏）
- **传输**：release 强制 HTTPS；QR 下载 token = HMAC 签名 + 30min exp
- **出境合规注意**：内地员工定位数据属敏感个人信息，若服务器在境外区需评估数据出境要求——立项时留档，不阻塞开发

## 9. 后端服务（licence-mobile-api · NestJS + TypeScript）

```
src/
├── main.ts / app.module.ts
├── auth/        # Entra idToken 校验(jwks-rsa)、session 签发、单设备吊销、02:00 过期
├── devices/     # push-token 注册/清理、device 绑定
├── sync/        # /sync/snapshot、/sync/batch（opId 幂等，事务内逐条处理）
├── jobs/        # 今日工单(指派+现场支援+开放)、5色分类标记、详情、depart-check
├── shops/       # client 硬件、SN 反查、维修历史(SR/RM)
├── parts/       # 型号→合用零件，最少存量排序
├── records/     # 维修单提交、照片接收(multer)、签署+GPS复核、SR发号(li_generate_number)
├── delivery/    # JPG 渲染(Handlebars HTML→puppeteer 截图 JPG)、QR token 签发
├── push/        # PushGateway 接口 + FcmGateway(firebase-admin) + UniPushGateway(预留)
├── notify/      # 工单增删改/转派 → 事件 → push 派发（PG LISTEN/NOTIFY 或轮询）
└── common/      # 信封拦截器、错误码 ExceptionFilter、审计日志、幂等工具
```

关键库：`jwks-rsa`（Entra 公钥）、`@nestjs/jwt`（自家 session）、`typeorm`（`synchronize:false`，只映射既有 li_* 表 + 新增 mobile_* 表走 migration）、`multer`（照片）、`firebase-admin`（FCM）、`puppeteer`（HTML→JPG）、`@nestjs/schedule`。

数据库新增表（不侵入 `li_*`）：`mobile_session`、`mobile_device`、`sync_operation`、`push_token`、`qr_token`、`photo_blob`（或对象存储）。

## 10. 风险清单

| 风险 | 对策 |
|---|---|
| 内地合规（地图/数据出境/备案） | MapProvider 预留；上线内地前做合规评审 |
| 整单离线的冲突复杂度 | opId 幂等 + 服务端权威 + removedByServer 标记 |
| Entra 在内地访问慢 | 可接受；必要时评估 Azure China 租戶（后期） |
| 无 GMS 设备推送 | PushGateway 抽象 + 二期 UniPush |
| JPG 排版随设备差异 | 服务端渲染，客户端不生成 |
