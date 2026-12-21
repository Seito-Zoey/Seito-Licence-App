# auth - 登录与会话模块（feature/auth）

> OTP 两步登录 + 单设备会话的完整闭环：流程、状态机、客户端校验、
> 防冲击策略、会话生命周期与错误处理。PRD P01–P03；路由 `/login` `/session-expired`。
> 服务端契约见 `app-api-guide-new.md` §1.3；错误文案见 `08-error-code-i18n.md`。

## 1. 总览

```
工号 → POST /auth/otp/send ──→ 邮件验证码
     ← OtpAwaitingCode ──── 6 位数字码输满自动提交
POST /auth/otp/verify ──→ {token, expiresAt, staff}
     → SessionStore 落盘 → AuthBloc(AuthAuthenticated)
     → router redirect '/' → socket 连接 + 拉工单
```

- **工号即 `staffId`**：7 位纯数字，不足前缀补零（保留前导零，不转数字）
- 验证码：6 位数字，10 分钟有效，错误超限（服务端 5 次）需重新获取
- 单设备：同一工号只有一个活跃会话；新登录顶掉旧设备
- token：24h，服务端存库（重启不掉线）；客户端存 Keychain /
  EncryptedSharedPreferences（`SecureSessionStore`）

## 2. 文件清单

| 层 | 文件 | 职责 |
|---|---|---|
| domain | `auth/domain/repositories/auth_repository.dart` | `sendOtp / verifyOtp / signOut / clearLocalSession / currentSession / signInWithMicrosoft(未实现)` |
| domain | `auth/domain/entities/{session,staff,otp_challenge}.dart` | Session（含 `isExpired`）、Staff、OtpChallenge（`emailMasked/expiresAt/resendAfterSec`） |
| data | `auth/data/repositories/api_auth_repository.dart` | POST `/auth/otp/send` `/auth/otp/verify` `/auth/logout`；工号归一化、会话解析（staffId 空 → FormatException 不落盘） |
| data | `auth/data/stores/secure_session_store.dart` | flutter_secure_storage；JSON 损坏/缺 `staffId` → 丢弃并清 key |
| bloc | `auth/bloc/otp_login_{cubit,state}.dart` | 页面级两步流编排 + 节流/计数 |
| bloc | `auth/bloc/auth_{bloc,event,state}.dart` | 全局会话态；登录/登出 droppable 防连点 |
| view | `auth/views/otp_login_{page,view,form}.dart` | 页面持有错误内联展示；表单校验+PIN 码格 |
| view | `auth/views/session_expired_page.dart` | 互踢/过期失效页（`?reason=kicked\|expired`） |
| shared | `shared/l10n/locale_cubit.dart` `language_file_codec.dart` | 界面语言；`apiValueForLocale` → `zh-CN/zh-TW/en` |
| shared | `shared/network/api_client.dart` `job_event_gateway.dart` | `tokenProvider` 每次请求现读 token；`onUnauthorized(401100-102)` 回调；`JobEventSource` connect/disconnect |
| app | `app/di.dart` `app/app.dart` `app/router.dart` | 装配 401 回调、AuthBloc↔socket/jobs 联动、auth redirect |

## 3. 流程·状态机

### 3.1 OtpLoginCubit（页面级，登录页内两步流）

```
OtpEnteringStaffCode ──sendOtp──→ OtpSending ──ok──→ OtpAwaitingCode
        ↑                            │                 │        │
        │                            └─fail─→ Failed ──┘        │verify
        │                            (回 OtpEnteringStaffCode)   ↓
        │                                              OtpVerifying
        │                                                 │
        │           ┌── otpInvalid/otpExpired 等 ─→ Failed ─┤
        │           │        └→ 回 OtpAwaitingCode（码未核销）  │
        │           ├── 409200 ─→ OtpSessionConflict ─→ Awaiting│
        │           │        （弹框；force 用同码重试，不核销） │
        │           └── 401105 或 本地累计 5 次 ─→ Failed ──────┘
        │                  └→ 回 OtpEnteringStaffCode（码已死，闭环）
        └──────────────────────────────────────────────────────
OtpAwaitingCode ──resend──→ OtpSending ──ok──→ OtpAwaitingCode（新 challenge）
verify 成功 → OtpVerified → page 转 AuthSessionEstablished → AuthBloc
```

瞬态：`OtpSending / OtpVerifying / OtpSessionConflict / OtpLoginFailed`；
`OtpLoginFailed` 恢复目标按场景选（Awaiting 或 Entering），不"回到原状"。

### 3.2 AuthBloc（全局会话）

| 状态 | 触发 | 路由效果 |
|---|---|---|
| `AuthInitial` → `AuthCheckInProgress` | `AuthStarted`（启动） | — |
| `AuthUnauthenticated` | 无存档/过期/登出/401100 | → `/login` |
| `AuthAuthenticated` | `AuthSessionEstablished` / 恢复成功 | 登录页 → `/` |
| `AuthSessionEnded(reason)` | 401101 互踢 / 401102 过期 | → `/session-expired?reason=...` |
| `AuthSubmitInProgress` / `AuthSubmitFailure` | `AuthLoginSubmitted`（仅 Microsoft 路径用；OTP 走 cubit） | → `/login` |

事件：`AuthStarted / AuthLoginSubmitted / AuthSessionEstablished /
AuthLogoutRequested / AuthSessionInvalidated / AuthTokenRejected`。

## 4. 校验与规则

### 4.1 客户端输入校验（提交前）

| 项 | 规则 | 位置 |
|---|---|---|
| 工号 | 非空、≤7 位、数字-only formatter；提交时 `padLeft(7,'0')` 回显 | `otp_login_form._validCode` |
| 工号归一化 | repo 再补零一次（双保险）；空 staffId 的会话按坏数据拒收 | `ApiAuthRepository.normalizeStaffCode`、`_parseSession`、`SecureSessionStore` |
| 验证码 | 6 位数字-only PIN 格；输满自动提交（`OtpVerifying` 中不重触发） | `otp_login_form._onCodeChanged`、`_PinCodeField` |
| 工号锁定 | 码发出后工号不可改（防码/号错配），「修改工號」回到第一步并清码 | form `enabled: challenge == null` |

### 4.2 频率与次数（客户端层；服务端 throttler + OTP 计数是权威）

| 策略 | 值 | 说明 |
|---|---|---|
| 发码节流 | ≥30s/次（成功发码才计时） | 防邮箱轰炸/工号枚举；冷却内 → `rateLimited` 不发请求 |
| 重发冷却（UI） | 60s 倒计时 | 来自 `challenge.resendAfterSec`（服务端 `cooldownEndsAt` 派生，缺省回退 60）；同一 challenge 重发不重置计时 |
| **验码失败解锁重发** | 立即 | `otp*` 失败 → `_lastSendAt=null` + `_resendAt=null`，可马上取新码 |
| 验码次数 | 服务端 401105；本地连错 5 次兜底 | 任一触发 → 回第一步重新发码（闭环，不留死码界面） |
| `otpExpired` | 留在等待态 | 走 resend 补码（最短路径） |
| 自动提交 | 仅 `OtpAwaitingCode` 时生效 | 验码中/冲突中不重复触发 |

### 4.3 服务端错误码 → App 行为

| 码 | HTTP | 含义 | App 行为 |
|---|---|---|---|
| `404104` | 404 | 工号不存在 | 提示检查工号（停第一步） |
| `400102` | 400 | 员工未绑定邮箱 | 提示联系管理员 |
| `401103` | 400 | 验证码错误 | 提示 + 清码重输 + 解锁重发；本地计数+1 |
| `401104` | 400 | 码过期/未申请 | 留等待态，resend 补码 |
| `401105` | 400 | 错误次数超限 | 回第一步（码已核销） |
| `409200` | 409 | 已有活跃会话 | 弹「已在其他裝置登入」确认 → `force:true` 同码重试 |
| `429100` | 429 | 限流 | 提示稍后再试 |
| `429200` | 429 | OTP 重发冷却（码仍有效） | `retryAfterSec` 透传 → 重发按钮按剩余秒数倒数 |
| `500101` | 500 | 邮件发送失败 | 提示稍后重试 |

> `401103`–`401105` 的 HTTP 是 **400 不是 401**：`ApiClient` 只对
> `401100–401102` 触发 `onUnauthorized`，OTP 表单错误不会误清会话。

### 4.4 会话生命周期与 WebSocket 闭环

```
启动 AuthStarted ─→ SecureSessionStore.read()
   ├─ 无/损坏/缺 staffId/已过期 → Unauthenticated → /login
   └─ 有效 → Authenticated → /（staffId 注入 JobsRepository + socket connect）

Authenticated ─→ 登出 AuthLogoutRequested → POST /auth/logout + 清本地 → /login
             ─→ 401100（token 被拒）→ clearLocalSession → /login（无失效页）
             ─→ 401101（互踢）/ 401102（02:00 过期）
                 → clearLocalSession（不调 logout！服务端会话已死）
                 → /session-expired?reason=kicked|expired（草稿保留）

登出/失效 → events.disconnect() + repo.clearLocalState()
再登录    → events.connect()（新握手带新 token）
         → connection=true → repo 补拉列表（_hasConnected 分支）
```

- `signOut()` 与 `clearLocalSession()` 严格分离：前者先调接口再清
  （接口失败不阻断）；后者只清本地——互踢/过期场景再调 logout 只会白换 401
- 401 回调在 `di.dart` 装配：`apiClient.onUnauthorized` → 401101→kicked、
  401102→expired、其余→`AuthTokenRejected`
- `app.dart` 监听 AuthBloc：`Authenticated` → socket connect +
  `repo.staffId`；失效 → socket disconnect + `repo.clearLocalState()`
  （清工单内存缓存，防换号串数据）
- `JobEventGateway`：`connect/disconnect` 幂等；`_wantConnect` 拦截
  in-flight open（token 拉取中被断开则不建连）；重连用全新 socket + 新 token
- `session.revoked` WS 事件 → 与 401101 同路径

### 4.5 语言链路

- `sendOtp` 带 `language` = `apiValueForLocale(Localizations.localeOf)`：
  `zh-CN / zh-TW / en`，服务端决定验证码邮件文案
- 界面默认预设繁中（不跟随系统；`LocaleCubit` null → `supportedLocales.first`）
- 缺省/无法识别 → 服务端回退 `zh-TW`；`apiValueForLocale` 对未识别
  locale 同样归 zh-TW
- TODO(api)：预留服务端下发账号语言后回填 `LocaleCubit.setLocale`

### 4.6 敏感数据纪律

- 日志只记 `staffCode / force / failure.code`；**验证码、token 不进日志**
- token 只存 secure storage，不落 SharedPreferences / 日志
- `signInWithMicrosoft` 真实实现抛 `UnsupportedError`（后端无 Entra 接口）；
  兜底 catch 不留提交中态

## 5. 测试覆盖（`test/features/auth/` + `test/shared/`）

| 文件 | 要点 |
|---|---|
| `otp_login_cubit_test.dart` | 409200 冲突→force 重试闭环；401105 回第一步；本地 5 次兜底；otpExpired 留态；发码节流不打服务端；resend 冷却；**验码失败后 resend 立即放行** |
| `api_auth_repository_test.dart` | staffId 补零；`language` 透传/缺省不带；signOut 先 logout 再清（失败仍清）；clearLocalSession 不发请求；缺 staffId 回执 → FormatException 不写会话 |
| `secure_session_store_test.dart` | 读写还原；坏 JSON / 缺 staffId 按坏数据丢弃 |
| `auth_bloc_test.dart` | TokenRejected/互踢只清本地（不调 logout）；LogoutRequested 走 signOut |
| `../shared/job_event_gateway_test.dart` | connect/disconnect 闭环：握手带 token、in-flight open 被断开拦截、再登录新 socket+新 token、no-op 安全 |

## 6. 边界与待办

- **HTTP 明文**：开发环境局域网直连，`network_security_config` 已按域名白名单收窄；上线前必须切 HTTPS（`AndroidManifest` TODO）
- **token 续期**：契约预留 `/auth/refresh`，客户端未实现；24h + 02:00(HKT) 边界，过期 → 401102 → 重新登录
- `AUTH_ENFORCE` 服务端开关：`false` 时不带 token 只记日志不拦截
- 401101 依赖 WS `session.revoked` 先到；WS 断开时由下一次 401 请求兜底
- `signInWithMicrosoft` 是 stub（后端无 Entra 接口）——`/login` 上的 Microsoft 入口尚不可用
