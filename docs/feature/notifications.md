# notifications - 通知中心（feature/notifications）

> 把 JobEventSource 的 CloudEvents 转成通知中心条目：去重、归属判定、
> 自操作抑制。路由：通知中心页（底部 tab/铃铛入口）。

## 1. 总览

```
JobEventSource.events → NotificationsCubit
  → 事件 → 提示类型映射（按 staffId 与 from/toAssigneeId 判归属）
  → id 去重（重连重放只提示一次）
  → isRecentLocalOp(jobId) → 本机写操作的回声不提示
  → state.lastJobEvent + 通知列表
```

## 2. 文件清单

| 层 | 文件 | 职责 |
|---|---|---|
| domain | `domain/repositories/push_gateway.dart` | 系统推送通道抽象（FCM/UniPush 预留） |
| bloc | `bloc/notifications_cubit.dart` | 事件→通知映射 + 去重 + 抑制 |
| shared | `shared/network/job_event_gateway.dart` | 事件源（socket 生命周期见 auth.md §4.4） |

## 3. 流程·状态机

| 事件 | 提示映射 |
|---|---|
| `job.updated` | 是我的单 → `job.updated`；非我 → `job.reassigned` |
| `job.created` | 指派给我 → `job.created` |
| `job.reassigned` | 带 from/to：to=我→`job.created`；from=我→`job.reassigned`；缺字段→`assigneeId` 启发式回退 |
| `job.cancelled`/`deleted` | 相关 → `job.cancelled` |
| `job.completed` | 相关 → `job.completed` |
| `session.revoked` | 独立流（app.dart → AuthBloc，不进通知中心） |

## 4. 校验与规则

| 项 | 规则 |
|---|---|
| 去重 | CloudEvents `id` 重放只提示一次；无 id 用 `time`+jobId 兜底键 |
| 自操作抑制 | `isRecentLocalOp(jobId)`（本机写后短窗口内不提示自己的操作回声） |
| 全量广播 | 服务端不按 staffId 分房间——归属全在客户端判（无关事件丢弃） |
| PII | 推送只带结构化字段（契约 §9 禁文案/客户信息）；展示文案本地组装，详情按 jobId 拉 `GET /jobs/{id}` |

## 5. 测试覆盖

| 文件 | 要点 |
|---|---|
| `notifications_cubit_test.dart` | reassigned from/to 归属（含空列表场景）；同 id 重放去重；不同 id 双提示 |

## 6. 边界与待办

- 服务端 TODO：按 staffId 分房间投递（当前全量广播 + 客户端过滤）
- FCM/UniPush 系统级推送未接（`PushGateway` 抽象预留；firebase_messaging 已在依赖）
- 断线重放依赖事件 id 去重——重连后列表补偿由 today_jobs 的 `_scheduleRefresh` 负责
