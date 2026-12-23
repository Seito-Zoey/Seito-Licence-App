# 08 — 错误码与 i18n 兜底机制

> 错误展示链路：后端信封码 → `FailureCode` → ARB 文案 → 用户。
> 原则：**Bloc/Domain 只传 code 不传文案**，文案映射只在 UI 层发生。

## 1. 链路总览

```
后端 envelope.code (int)          例: 403101
   │  ApiException.failureCodeFrom()      lib/shared/network/api_exception.dart
   ▼
FailureCode (enum)                例: FailureCode.geofenceReject
   │  Failure(code, rawCode: 信封码)      lib/shared/error/failure.dart
   ▼
Bloc state 携带 Failure
   │  context.messageForFailure(failure)  lib/shared/l10n/failure_l10n.dart
   ▼
ARB 文案 (context.l10n.error*)    lib/l10n/app_{en,zh_CN,zh_TW,zh}.arb
```

## 2. 信封码 → FailureCode 映射表

`ApiException.failureCodeFrom(int)`（对齐 docs/api/app-api-guide §3.1 当前码 + §3.2 预留码）：

| 信封码 | 含义 | FailureCode | ARB key |
|---|---|---|---|
| 400100 | 参数不合法 | `badRequest` | `errorBadRequest` |
| 400101 | opId 重复（预留） | `idempotentConflict` | `errorIdempotentConflict` |
| 400102 | 工号未绑定邮箱 | `noEmailBound` | `errorNoEmailBound` |
| 401100 | 未登录 / token 无效 | `unauthorized` | `errorUnauthorized` |
| 401101 | 会话被新登录顶掉 | `sessionRevoked` | `errorSessionRevoked` |
| 401102 | 会话自然过期（24h） | `sessionExpired` | `errorSessionExpired` |
| 401103 | 验证码错误 | `otpInvalid` | `errorOtpInvalid` / `errorOtpInvalidAttempts`（带 remainingAttempts 时） |
| 401104 | 验证码过期 / 未申请 | `otpExpired` | `errorOtpExpired` |
| 401105 | 验证码错误次数超限 | `otpAttemptsExceeded` | `errorOtpAttemptsExceeded` |
| 403100 | 接口仅限 App | `forbidden` | `errorForbidden` |
| 403101 | 围栏拒绝（预留） | `geofenceReject` | `errorGeofenceReject` |
| 403102 | 负责人进度不允许该迁移 | `illegalTransition` | `errorIllegalTransition` |
| 403103 | 工号离职/停职禁登录 | `forbidden` | `errorForbidden` |
| 404000 | 路由/方法不存在 | `notFound` | `errorNotFound` |
| 404100 | 工单不存在 | `jobNotFound` | `errorJobNotFound` |
| 404101–404103 / 404105–404107 | SN / 客户 / 零件 / 门店等不存在 | `notFound` | `errorNotFound` |
| 404104 | 工号不存在（预留） | `staffNotFound` | `errorStaffNotFound` |
| 409000 / 409100 / 409101 | 幂等冲突（预留） | `idempotentConflict` | `errorIdempotentConflict` |
| 409200 | 工号已有活跃会话 | `sessionOccupied` | `errorSessionOccupied`（二次确认后 force 重试） |
| 413100 | 文件过大（预留） | `fileTooLarge` | `errorFileTooLarge` |
| 415100 | 媒体类型不支持（预留） | `unsupportedMediaType` | `errorUnsupportedMediaType` |
| 429100 | 触发限流 | `rateLimited` | `errorRateLimited` |
| 429200 | 验证码重发冷却 | `rateLimited` | `errorRateLimited`（data.retryAfterSec 透传倒数） |
| 500100 / 500101 | 服务端错误 / 邮件发送失败 | `server` | `errorServer` |
| 501000 | 接口尚未实现 | `notImplemented` | `errorNotImplemented` |
| dio 传输层失败 | — | `network` | `errorNetwork` |
| **未列出的 4xx** | — | `unknown`（兜底①） | `errorUnknownWithCode` |
| **未列出的 5xx** | — | `server`（兜底①） | `errorServer` |

仅客户端使用的 code（不来自信封）：`requiredPhotoMissing` → `errorPhotoRequired`；
`jobReassigned`（WS 事件语义，信封码里已无对应）→ `errorJobReassigned`。

error `data` 透传字段：`retryAfterSec`（429200 倒数）、`remainingAttempts`（401103 剩余次数）——经 `Failure` 同名字段上抛给 UI。

## 3. 三层兜底机制

### ① 信封码兜底（api_exception.dart）

未在映射表内的码按区间收敛：`400000–499999 → unknown`，`>=500000 → server`，其他 → `unknown`。
原始码经 `Failure.rawCode` 上抛，不丢信息。

### ② 运行期文案兜底（failure_l10n.dart）

UI 统一入口 `context.messageForFailure(failure)`：

```dart
String messageForFailure(Failure failure) {
  // 401103 带 remainingAttempts 时拼剩余次数
  if (failure.code == FailureCode.otpInvalid &&
      failure.remainingAttempts != null) {
    return l10n.errorOtpInvalidAttempts(failure.remainingAttempts!);
  }
  return switch (failure.rawCode) {
    final int raw when failure.code == FailureCode.unknown =>
      l10n.errorUnknownWithCode('$raw'), // "發生錯誤，請稍後再試。（403199）"
    _ => messageFor(failure.code),
  };
}
```

未识别码用户看到通用文案 + 原始码括号，报障时可直接报码；已识别码永远只见友好文案，不见裸码。

### ③ 编译期兜底（穷举 switch）

`messageFor(FailureCode)` 是无 `_` 的穷举 switch——**新增 FailureCode 不补 ARB 映射会编译失败**，不存在漏配。
测试 `test/shared/error_code_test.dart` 再加一道保险：遍历 `FailureCode.values` 断言每个 code 都有非空文案。

## 4. 新增错误码的步骤

1. 契约侧：在 `docs/03-api-contract.md` §1.2 登记表内码；
2. `FailureCode` 加枚举值（若语义新）→ 编译器立刻列出所有待补 `messageFor` 分支；
3. `ApiException.failureCodeFrom` 加映射行；
4. 4 个 ARB 加 `errorXxx` key → `flutter gen-l10n`；
5. `error_code_test.dart` 的 `cases` 表加一行。

## 5. 使用约定

- views 里展示错误一律 `context.messageForFailure(failure)`（failure 为 `Failure` 对象）；
  只有 `FailureCode` 没有 `Failure` 时用 `messageFor(code)`。
- 后端 `message` 字段是英文调试说明，**永不直接展示**。
- SnackBar / 三态错误页共用该入口，不要在 view 里写死文案。
