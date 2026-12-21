# job_detail - 工单详情（feature/job_detail）

> 工单只读详情页：8 字段 + 保养/备注，以及出发（「我現在過去」）与到场入口。
> PRD P05；路由 `/job/:id`。契约：`app-api-guide-new.md` §3（详情/状态流转）。

## 1. 总览

```
/job/:id → JobDetailBloc 加载详情 → 字段表格（只读）
按钮按 myStatus 分流：
  pending → 我現在過去（主，depart；名下在途单先阻断，再弹 1h 预订冲突警告）
          + 到場確認（次，进 /job/:id/arrive——「非強制」直达場入口；
            无冲突不弹窗直接导航，有冲突弹同一警告窗）
  enRoute → 到場確認（主）+ 取消前往（次，EN_ROUTE→PENDING）
  onSite → 進入店舖（主，→ /job/:id/shop）+ 取消到場（次，ON_SITE→EN_ROUTE）
  repairing 等 → 继续维修 → /job/:id/repair
```

## 2. 文件清单

| 层 | 文件 | 职责 |
|---|---|---|
| bloc | `bloc/job_detail_{bloc,event,state}.dart` | 详情加载态 |
| view | `views/job_detail_{page,view}.dart` | 字段表 + 状态分流按钮；时间格式走 `shared/format/date_time_format.dart` |

## 3. 流程·状态机

- `JobDetailInitial → LoadInProgress → LoadSuccess(job) | LoadFailure`
- depart 链路：`DepartRequested → Checking(fetch) → Blocked(在途单) | Confirming(冲突列表) → Submitting → Ready`
- 到場入口（pending 次按钮）：`GoArrivalRequested → 同一套 Checking → Blocked | Confirming(forArrival)`；
  Confirming 无冲突 → **不弹窗直接导航** `/job/:id/arrive`（PRD 无此确认弹窗）；
  有冲突 → 警告窗确认后导航。到场 PATCH 在 P06 由 ArrivalBloc 组合 depart+arrive
- 回退链路：`DepartCancelRequested`（enRoute→pending）/ `ArriveCancelRequested`（onSite→enRoute）——后者即「释放一人一单占用」的出口
- depart 写操作经 `JobsRepository.depart`（arrival 模块编排围栏/冲突校验）
- 导航：`context.push` 入 shop/repair 子树；返回链经 `AppBackButton` 的
  `context.pop()`（go_router RouterDelegate，跨 ShellRoute 嵌套 Navigator 正常）

## 4. 校验与规则

| 项 | 规则 | 位置 |
|---|---|---|
| 一人一单 | depart/到場確認 前 `findActiveJobs(fetchTodayJobs())` 命中在途单（enRoute/onSite/repairing/awaitingSign，排除自身）→ **阻断**弹窗（`JobDetailBlocked`，可跳在途单详情）；先于预订冲突检查 | `today_jobs/domain/usecases/active_jobs.dart` + Bloc |
| 1h 预订冲突 | depart/到場確認 前有 `booked_today`/`booked_future` 且 `expectedArriveAt` ≤60min 的其他单 → 警告弹窗，确认钮统一「確定前往」（PRD 3.3，不分入口） | Bloc `_precheckThenConfirm` |
| 状态流转 | 服务端 `PATCH /jobs/{id}/status` 转移表；非法组合 `403102`，幂等（同态 200） | repo |
| 围栏 | 服务端 `GEOFENCE_ENABLED` 控制（默认关）；开时 >100m → `403101` | arrive 提交 |

### 错误码 → App 行为

| 码 | HTTP | 含义 | App 行为 |
|---|---|---|---|
| `404100` | 404 | 工单不存在 | 提示 + 刷新列表 |
| `403101` | 403 | 超 100m 围栏 | 提示靠近店铺重试 |
| `403102` | 403 | 状态不允许该操作 | 刷新后重试 |

## 5. 测试覆盖

| 文件 | 要点 |
|---|---|
| `../app/router_back_test.dart` | `/job/:id` + 内嵌 ShellRoute 逐级 pop 回 `/`（嵌套 Navigator 回归） |

## 6. 边界与待办

- 「一人一单」仅客户端预检：服务端 `staffStatusPatch` 无此约束，双设备同时操作 /
  后台改派可绕过，二期服务端兜底后把对应 4xx 映射到同一句文案
- 详情为**只读**：编辑一律进维修流程（repair 模块）
- `serviceTime` 等可空字段显示 `—`；日期统一 `fmtDateTime/fmtDateTimeRaw`
