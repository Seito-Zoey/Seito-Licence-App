# sync - 离线补传（feature/sync）

> outbox 批量补传框架：离线时操作入队，恢复后按 opId 幂等补传。
> 契约 `03-api-contract.md` §4——**注意旧接口 `POST /sync/batch` 服务端已停用（固定 501）**。

## 1. 总览

```
操作 → OutboxStore 入队（opId/clientTs/payload）
  → 恢复在线 → POST /sync/batch（opId 幂等：重发返回首次结果；同 opId 不同 payload → 409100）
```

## 2. 文件清单

| 层 | 文件 | 职责 |
|---|---|---|
| domain | `domain/repositories/outbox_store.dart` | 队列接口 |
| data | `data/in_memory_outbox_store.dart` | 进程内队列 |
| bloc | `bloc/sync_bloc.dart` | 同步编排 + pendingUploads 计数（主页顶部横幅） |

## 3. 流程·状态机

- SyncBloc 暴露 `pendingUploads` → `today_jobs` 主页顶部显示待传横幅
- 顺序处理、独立成败；`clientTs` 落库标 `offlineReported=true`

## 4. 校验与规则

| 项 | 规则 |
|---|---|
| 幂等 | opId 去重；`409100` 按"已同步"处理 |

## 5. 测试覆盖

| 文件 | 要点 |
|---|---|
| — | — |

## 6. 边界与待办

- ⚠️ **`POST /sync/batch` 已停用**（服务端固定 501，`app-api-guide-new.md` 有警告）——
  当前写操作一律直发；本模块是**预留框架**，真实离线队列等接口恢复后启用
- outbox 为进程内——持久化（重启不丢队列）是上线前置条件
- 启用后注意：`_sendOp` 逐条补传 `job.depart/job.arrive` 时**不经过** Bloc 层的
  「一人一单」预检（`findActiveJobs` 只在 depart/arrive 编排处跑）——
  离线积压的到场操作重放可绕过前端拦截，届时要么服务端已补 `staffStatusPatch`
  检查，要么补传前加同款预检
