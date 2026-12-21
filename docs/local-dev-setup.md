# 本地开发环境启动与调试指南

记录本机（Windows）跑通 `seito-licence-sever` + App 联调的完整步骤。

## 环境概况

| 组件 | 位置 / 说明 |
|---|---|
| NestJS 服务端 | `D:\work\SeitoLicence\seito-licence-sever`，端口 `3000`，全局前缀 `/api` |
| PostgreSQL 16 | 安装于 `D:\software\PostgreSQL\16`（无 Docker、无 Windows 服务） |
| 数据目录 | `D:\work\SeitoLicence\pgdata`（initdb 新建，超级用户 `seito` / scram 认证） |
| 数据库 | `seito_licence`，连接串 `postgresql://seito:seito@localhost:5432/seito_licence` |
| 本机局域网 IP | WLAN `192.168.9.112`，以太网 `192.168.6.103`（会变，用 `ipconfig` 确认） |

> 注意：Postgres 是用 `pg_ctl` 直接启动的进程，**不是 Windows 服务，重启电脑后需要重新执行下面第 1 步**。

## 启动服务端

```powershell
# 1. 启动 Postgres（开机后只需跑一次；已在运行会提示 "已启动" 可忽略）
& "D:\software\PostgreSQL\16\bin\pg_ctl.exe" -D "D:\work\SeitoLicence\pgdata" -l "D:\work\SeitoLicence\pgdata\postgres.log" start

# 2. 启动 NestJS（watch 模式）
cd D:\work\SeitoLicence\seito-licence-sever
npm run start:dev
```

### 验证

```powershell
Invoke-RestMethod http://localhost:3000/api/health
# 期望返回 data.db == "up"
```

### 停止

```powershell
# 停 NestJS：Ctrl+C 即可
# 停 Postgres：
& "D:\software\PostgreSQL\16\bin\pg_ctl.exe" -D "D:\work\SeitoLicence\pgdata" stop
```

## 数据库连接工具（DBeaver 等）

数据库监听 `localhost:5432`（**不是** 3000，3000 是 NestJS API 端口）。「主机」模式按字段填：

| 字段 | 值 |
|---|---|
| 主机 | `localhost`（不要带 `postgresql://` 前缀） |
| 端口 | `5432` |
| 数据库 | `seito_licence` |
| 用户名 | `seito` |
| 密码 | `seito` |

「URL」模式则填 JDBC 格式（注意和 `.env` 的 Prisma 连接串格式不同，不能混用）：

```
jdbc:postgresql://localhost:5432/seito_licence
```

常见坑：把整串 `postgresql://seito:seito@localhost:5432/seito_licence` 粘进「主机」字段，会被当主机名拼出 `Unable to parse URL` 错误。

## 首次初始化（已做过，仅换机器/重建时参考）

```powershell
# 建集群（目录为空才可 initdb；安装目录 D:\software\PostgreSQL\16 无写权限，所以放 work 下）
& "D:\software\PostgreSQL\16\bin\initdb.exe" -D "D:\work\SeitoLicence\pgdata" -U seito -A scram-sha-256 --pwfile=<密码文件> -E UTF8 --locale=C

# 建库
$env:PGPASSWORD="seito"
& "D:\software\PostgreSQL\16\bin\psql.exe" -U seito -h localhost -d postgres -c "CREATE DATABASE seito_licence;"

# 依赖 + 迁移 + 种子数据
cd D:\work\SeitoLicence\seito-licence-sever
npm install            # postinstall 自动 prisma generate
npm run db:deploy      # prisma migrate deploy
npm run db:seed        # prisma/seed.sql
```

## App 端配置（Seito-Licence-App）

API 地址在 `lib/shared/network/api_config.dart`，通过 `--dart-define=API_BASE_URL=...` 覆盖；默认写死 `192.168.9.59`，**不是本机，必须传 define**。

| 运行目标 | `API_BASE_URL` |
|---|---|
| Android 模拟器 | `http://10.0.2.2:3000/api`（10.0.2.2 即宿主机） |
| iOS 模拟器 / Windows 桌面 | `http://localhost:3000/api` |
| 真机（同一 WiFi） | `http://192.168.9.112:3000/api`（以 `ipconfig` 实际 IP 为准） |

```powershell
cd D:\work\SeitoLicence\Seito-Licence-App
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
flutter run --dart-define=API_BASE_URL=http://192.168.9.112:3000/api
```

- WS 推送地址自动从 baseUrl 派生（`/api` → `/ws`），无需单独配置。
- 工单/认证 fake 实现已移除，`JobsRepository`/`AuthRepository` 永远接真实接口，无需 `MOCK_*` dart-define。
- 真机调试需在 Windows 防火墙放行 3000 端口。

## 常见问题

| 现象 | 排查 |
|---|---|
| App 连不上 / 超时 | 先确认 `Invoke-RestMethod http://localhost:3000/api/health` 在本机通；真机确认 IP 和防火墙 |
| 服务端报数据库连接失败 | 5432 未监听 → Postgres 没启动，跑启动第 1 步；日志在 `D:\work\SeitoLicence\pgdata\postgres.log` |
| 启动日志 `MAIL_* 未配置完整` | 邮件发送已禁用，属预期；需要 OTP 邮件时补 `MAIL_*` 环境变量到 `.env` |
| `node_modules` 缺失 / prisma client 报错 | `npm install`（自动生成 client），或单独 `npm run db:generate` |
| 数据库结构变了 | `npm run db:deploy`；改 schema 后用 `npm run db:migrate` |

## 其他

- 若要把 Postgres 注册为开机自启的 Windows 服务，可用 `pg_ctl register`（需管理员权限），目前是手动启动模式。
