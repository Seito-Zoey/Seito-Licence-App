# 日志与可观测性

> 《Flutter 开发规范》分册 · 返回索引：[SKILL.md](SKILL.md)
>
> 本册回答：哪些事件必须记日志、谁负责记、怎么记、哪些东西绝对不能进日志。

## 7. 日志与可观测性

> 原则：**重要事件必留痕；日志只记「谁、对什么、做了什么、结果如何」，不记隐私。**

### 7.1 什么算「重要事件」（必须记录）

| 事件 | 级别 | 必带字段 |
|---|---|---|
| 工单状态流转 | info | `orderId`, `action`, `from`, `to`, `operatorId`, `durationMs` |
| 接单 / 拒单 / 转派 / 取消 | info | `orderId`, `action`, `reasonCode` |
| 非法迁移 / Guard 拒绝 | warn | `orderId`, `from`, `action`, `rejectReason` |
| 登录 / 登出 / Token 刷新失败 | info / warn | `userId`, `result`, `errorCode` |
| 推送收到 / 解析失败 | info / error | `messageId`, `orderId`, `result` |
| 网络失败 | warn | `method`, `endpoint`, `statusCode`, `retryCount`, `errorCode` |
| 未捕获异常 | error | `bloc` / `event`, `stackTrace` |
| App 启动 / 版本升级 | info | `appVersion`, `buildNumber`, `osVersion` |

**不需要**记录：Tab 切换、输入框每次变化、列表滚动、纯 UI 状态。
这些用 debug 级别，release 关闭。

### 7.2 分层：谁写日志

- **Bloc**：只记录「意图」（收到什么事件），通过 `BlocObserver` 统一做，
  **不要在每个 handler 里手写日志**。
- **UseCase**：记录「业务结果」（迁移成功 / 被拒绝 + 耗时），这是审计的主来源。
- **Repository / DataSource**：记录「IO 结果」（请求、状态码、重试），**不记录 body**。
- **UI**：不写业务日志，只允许 debug 级埋点。

### 7.3 BlocObserver：全局唯一入口

`Bloc` 是事件驱动的（`add(event)` → `on<Event>` handler → `emit(state)`），
所以「收到什么事件」有一个天然的统一钩子：`BlocObserver.onEvent`。

```dart
class AppBlocObserver extends BlocObserver {
  AppBlocObserver(this._logger);
  final AppLogger _logger;

  @override
  void onEvent(Bloc bloc, Object? event) {
    super.onEvent(bloc, event);
    if (event is LoggableEvent) {
      _logger.info('bloc.event', fields: {
        'bloc': bloc.runtimeType.toString(),
        'event': event.runtimeType.toString(),
        ...event.logFields,
      });
    }
  }

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    _logger.error(
      'bloc.error',
      fields: {'bloc': bloc.runtimeType.toString()},
      error: error,
      stackTrace: stackTrace,
    );
    super.onError(bloc, error, stackTrace);
  }
}

// main.dart
Bloc.observer = AppBlocObserver(AppLogger.instance);
```

**只有重要事件实现 `LoggableEvent`**，避免把 UI 噪音也打进日志：

```dart
abstract interface class LoggableEvent {
  Map<String, Object?> get logFields;
}

final class WorkOrderActionRequested extends WorkOrderEvent
    implements LoggableEvent {
  const WorkOrderActionRequested(this.action, {required this.orderId});

  final WorkOrderAction action;
  final String orderId;

  @override
  Map<String, Object?> get logFields => {
        'orderId': orderId,
        'action': action.name,
      };

  @override
  List<Object?> get props => [action, orderId];
}
```

> `onEvent` 会在事件进入 handler **之前**触发；它拿不到结果。
> 「结果」由 UseCase 记录（§7.4），两者用 `orderId` + `action` 串起来。

### 7.4 业务结果日志（UseCase）

```dart
class AdvanceWorkOrder {
  AdvanceWorkOrder(this._repo, this._clock, this._logger, this._session);

  Future<WorkOrder> call({
    required String orderId,
    required WorkOrderAction action,
  }) async {
    final started = _clock.nowUtc();
    final operatorId = _session.userId; // 操作人来自会话，不由 UI 传入
    final order = await _repo.findById(orderId);
    final from = order.status;
    final to = WorkOrderStateMachine.next(from, action); // 非法会抛

    final updated = await _repo.updateStatus(orderId, to);
    await _repo.appendHistory(
      WorkOrderStatusChange(
        orderId: orderId,
        from: from,
        to: to,
        action: action,
        operatorId: operatorId,
        at: _clock.nowUtc(),
      ),
    );

    _logger.info('work_order.transition', fields: {
      'orderId': orderId,
      'action': action.name,
      'from': from.name,
      'to': to.name,
      'operatorId': operatorId,
      'durationMs': _clock.nowUtc().difference(started).inMilliseconds,
    });
    return updated;
  }
}
```

### 7.5 结构化字段与 PII 红线

- 日志必须是**结构化字段**（key-value），不要拼字符串：
  `log('接单 order=$id')` ❌ / `log('work_order.accept', fields: {...})` ✅
- **禁止记录**：客户姓名、电话、地址、签名 / 照片 URL、Token、密码、身份证、支付信息。
- 需要关联客户时只记内部 `customerId`，不记明文。
- `AppLogger` 只接受 `Map<String, Object?>`，值只允许 `String` / `num` / `bool`（白名单）。
- 错误对象只记 `runtimeType` + `errorCode`，**不记 `toString()`**（可能带请求体）。

### 7.6 日志落地

- `shared/logging/app_logger.dart` 定义接口（`info/warn/error`），Domain 只依赖接口。
- Debug：`dart:developer` 的 `log(name: 'app')`。
- Release：批量缓冲 + 上报（Sentry / 自建），上报失败**不阻塞业务**。
- 高频事件（定位上报、列表刷新）采样，避免刷爆。

### 7.7 日志 ≠ 审计表

| | 审计表（[state-machine.md](state-machine.md) §3.5） | 日志（本册） |
|---|---|---|
| 性质 | 业务事实 | 运维观测 |
| 存储 | 数据库，可查询 | 本地缓冲 + 上报 |
| 丢失后果 | 事故 | 可接受 |
| 可否采样 | 否 | 可以 |

两者都要有，不能互相替代。
