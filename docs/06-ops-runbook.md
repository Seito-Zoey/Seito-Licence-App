# 06 - 运维与配置手册（Runbook）

## 1. 环境与构建

| 环境 | 命令 |
|---|---|
| 本地联调 | `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api` |
| 真机同网段 | `flutter run --dart-define=API_BASE_URL=http://<局域网IP>:3000/api` |
| Release | `flutter build apk --release --dart-define=API_BASE_URL=https://api.<domain>/api`<br>`flutter build ipa --release --dart-define=API_BASE_URL=https://api.<domain>/api` |

> 明文 HTTP 只在 `android/app/src/debug/AndroidManifest.xml` 放开 `usesCleartextTraffic`；release 必须 HTTPS。

## 2. 外部服务配置清单

| 服务 | 配置项 | 位置 |
|---|---|---|
| Microsoft Entra ID | App Registration（双端 redirect URI：`msauth://<bundle>/<sig>`）、`client_id`、tenant | `assets/auth_config.json` + 各端工程 |
| Firebase | `google-services.json`(Android) / `GoogleService-Info.plist`(iOS)；FCM；iOS 另配 APNs key | `android/app/`、`ios/Runner/` |
| Google Maps | API key（Android/iOS 分开，限制包名+签名） | `AndroidManifest.xml` / `AppDelegate` |
| 高德地图 | key（双端，预留） | 同上，按 MapProvider 切换 |
| UniPush（二期） | appid/appkey | 推送通道抽象实现内 |

## 3. 后端部署（licence-mobile-api · NestJS）

- 部署：同一 Azure VM，Node 22 LTS（nodesource/nvm 安装），`node dist/main.js` 由 systemd unit `licence-mobile-api.service` 托管（或 PM2，二选一统一）
- 端口：`3000` 内部 → nginx 反代 `443`（HTTPS，公网唯一入口）；PG 5432 保持仅本机/办公室 IP
- 配置：`.env` / `ConfigModule` 注入 DB 连接、Entra `tenantId/audience`、FCM service account、JPG/照片存储目录
- 日志：pino/winston 滚动文件 + traceId；审计（登录/到場/簽署/转派）落 `mobile_audit_log`
- 注意：puppeteer 需 Linux 字体（含 CJK `fonts-noto-cjk`）否则 JPG 中文乱码

## 4. 运维操作

| 场景 | 操作 |
|---|---|
| 员工被踢无法登录 | 查 `mobile_session` revoked 记录；引导重新登录 |
| 工单未推送 | 查 push_token 表 + 推送派发日志（traceId 对 FCM 返回码） |
| 补传单堆积 | 查 `sync_operation` 结果列；4xx reject 需人工看 job 归属/围栏 |
| QR 过期投诉 | 正常行为（30min）；指引「重新生成 QR Code」 |
| 02:00 登出疑问 | 设计行为；已存草稿/待传数据仍在，重登自动续传 |

## 5. 版本与发布

- `version: x.y.z+n`（pubspec）；双端同版本发布
- 发版检查：契约未破坏（信封/错误码向后兼容）、迁移表测试全绿、`flutter analyze` 0 警告
