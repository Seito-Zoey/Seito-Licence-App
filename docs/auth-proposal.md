# 登录会话方案提议：长效会话（OTP 激活一次，长期免登）

> 面向服务端。OTP 已从「每次登录收邮件」演进为「设备激活仪式」+ 单设备互踢
> （已实现），剩余痛点是 token 24h 硬过期。最后更新：2026-12-17。

## 0. 现状（app-api-guide-new.md 最新版已落地）

```
POST /api/auth/otp/send    { "staffId" }              → { emailMasked, expiresAt }
POST /api/auth/otp/verify  { "staffId", "code" }      → { token(24h), expiresAt, staff }
POST /api/auth/otp/verify  { ..., "force": true }     → 409200 确认后顶掉旧会话
WS  session.revoked                                 → 旧设备即时被踢（401101 兜底）
```

已实现（本提议早期版本对应项）：

- **会话落数据库**，服务端重启不掉线 ✓（原痛点 1 已解决）
- **单设备登录**：同号 verify 不带 `force` 且有活跃会话 → `409 + 409200`
  （验证码不核销），App 弹确认框后带 `force: true` 重试 ✓
- **旧设备即时踢出**：WS `session.revoked`（仅推该工号连接）+ `401101` 兜底 ✓
- `AUTH_ENFORCE` 本地已 `true`：401100 无效 / 401101 互踢 / 401102 自然过期 ✓

## 1. 剩余痛点：token 24h 硬过期

OTP 发放频率已从「每次登录」降为「每天一次 + 换机/被踢时」，
但 24h 到期无刷新通道，师傅仍需每天收一封邮件。
邮件延迟/进垃圾箱仍是登录路径上唯一的外部依赖。

## 2. 提议的契约改动（仅剩 refresh）

### `POST /api/auth/otp/verify` 响应增加 `refreshToken`

```jsonc
// res.data：accessToken 仍 24h，新增 refreshToken（30d 建议值）
{ "token": "...", "refreshToken": "...", "expiresAt": "...", "staff": { ... } }
```

- 落 `mobile_session` 表时 refreshToken 也只存哈希。
- 被 force 顶掉的会话连同 refreshToken 一起 revoke。

### 新增 `POST /api/auth/refresh`

```jsonc
// req
{ "refreshToken": "..." }

// res.data
{ "token": "...", "refreshToken": "...(轮换)", "expiresAt": "..." }
```

- refresh token **轮换**：每次刷新签发新 refreshToken，旧的立即作废，防截获重放。
- refreshToken 失效/被 revoke → `401102`（走现有自然过期路径）。

### `POST /api/auth/logout`（可选）

revoke 当前 session + refreshToken；不调则 token 到期自然失效亦可。

## 3. App 端配套（届时要做，量不大）

- `Session` 增加 `refreshToken` 字段，随 session 落 secure storage。
- `ApiClient` 收到 `401100` → 先 `refresh` 重试一次原请求 → 仍 401 再清会话回登录
  （`onUnauthorized` 钩子已就位，前置一个 refresh 即可）。
- 互踢/过期路径（401101/401102 + `session.revoked`）已按现行契约实现完毕，不变。

## 4. 效果

- OTP 从「每天一次」降为「30 天活跃窗口内零次」，换机/被踢/超期才收邮件。
- 不建密码体系：`mn_staff.password` 字段保留不动，将来要加密码登录可并存。

## 5. 未决项（待服务端确认）

- `refreshToken` 有效期建议值（30d / 90d）与不活跃失效策略。
- `mobile_session` 是否加 `last_seen_at` / `device_name` 便于后台查看登录设备。
- PRD 的「每日 02:00 强制过期」服务端标注未实现：建议正式废弃，
  或改为「N 天不活跃失效」的等价审计口径。
