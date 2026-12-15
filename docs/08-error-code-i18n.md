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

`ApiException.failureCodeFrom(int)`（docs/03-api-contract.md §1.2 的实现）：

| 信封码 | 含义 | FailureCode | ARB key |
|---|---|---|---|
| 400100 | 参数校验失败 | `badRequest` | `errorBadRequest` |
| 400101 | opId 重复/格式非法 | `idempotentConflict` | `errorIdempotentConflict` |
| 401100 | token 失效 | `unauthorized` | `errorUnauthorized` |
| 401101 | SESSION_REVOKED（互踢） | `sessionRevoked` | `errorSessionRevoked` |
| 401102 | SESSION_EXPIRED（02:00） | `sessionExpired` | `errorSessionExpired` |
| 403100 | 工单已转派非本人 | `jobReassigned` | `errorJobReassigned` |
| 403101 | GEOFENCE_REJECT（>100m） | `geofenceReject` | `errorGeofenceReject` |
| 403102 | 状态不允许该操作 | `illegalTransition` | `errorIllegalTransition` |
| 404100 | 工单不存在 | `jobNotFound` | `errorJobNotFound` |
| 404101 / 404102 | SN / SR 单不存在 | `notFound` | `errorNotFound` |
| 409100 | 幂等冲突 | `idempotentConflict` | `errorIdempotentConflict` |
| 500xxx | 服务端错误 | `server` | `errorServer` |
| dio 传输层失败 | — | `network` | `errorNetwork` |
| **未列出的 4xx** | — | `unknown`（兜底①） | `errorUnknownWithCode` |
| **未列出的 5xx** | — | `server`（兜底①） | `errorServer` |

仅客户端使用的 code（不来自信封）：`requiredPhotoMissing` → `errorPhotoRequired`。

## 3. 三层兜底机制

### ① 信封码兜底（api_exception.dart）

未在映射表内的码按区间收敛：`400000–499999 → unknown`，`>=500000 → server`，其他 → `unknown`。
原始码经 `Failure.rawCode` 上抛，不丢信息。

### ② 运行期文案兜底（failure_l10n.dart）

UI 统一入口 `context.messageForFailure(failure)`：

```dart
String messageForFailure(Failure failure) => switch (failure.rawCode) {
      final int raw when failure.code == FailureCode.unknown =>
        l10n.errorUnknownWithCode('$raw'), // "發生錯誤，請稍後再試。（403199）"
      _ => messageFor(failure.code),
    };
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
