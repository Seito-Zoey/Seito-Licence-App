# today_jobs - 今日 Call 列表（feature/today_jobs）

> 登录后的主页：当日工单卡片列表、分类筛选、实时推送刷新。
> PRD P04 / P22；路由 `/`。契约：`app-api-guide-new.md` §2（列表）、§9（推送）。

## 1. 总览

```
AuthBloc(Authenticated) → repo.staffId = session.staff.code（仅事件归属过滤）
                        → TodayJobsStarted（首次拉取须等会话建立——
                          启动即拉会拿到 401100，错误态挂到登录后）
GET /jobs?status=OPEN&limit=200  → data.jobs[] → 卡片（归属按 token 推导，不再传 staffId）
GET /jobs/{jobNo}（fetchJob）    → data 即工单本体，详情页 WS 事件重拉用；
                                  404 → null 并移出缓存
JobEventSource 事件 → 防抖 300ms 重拉 → watchTodayJobs 广播
完工单（/jobs 只回 OPEN）→ 本地 _completedCache 合并 → 绿色已完成卡
```

## 2. 文件清单

| 层 | 文件 | 职责 |
|---|---|---|
| domain | `domain/entities/job.dart` | Job（`createStaff` 建单负责人、`myStatus`、`category` 五色分类、shopCode/lat/lng） |
| domain | `domain/repositories/jobs_repository.dart` | `fetchTodayJobs / watchTodayJobs / fetchJob / depart / arrive / submit / refresh` |
| data | `data/repositories/api_jobs_repository.dart` | 列表+写操作+事件联动+已完成本地合并（唯一实现，fake 已随真实接口落地移除） |
| bloc | `bloc/today_jobs_{bloc,event,state}.dart` | 列表加载态、筛选态 |
| view | `views/today_jobs_{page,view}.dart` `widgets/job_card.dart` | AppBar+AccountActions 在 page 层；卡片点击分流 |

## 3. 流程·状态机

- 状态：`TodayJobsInitial → LoadInProgress → LoadSuccess(jobs, failure?) | LoadFailure`
- 事件流：`JobEventSource.events` → `switch(type)`：
  - `job.completed` → `_markCompleted`（置 completed + 入保留列表；guide §5.3 实际无此事件，预留）
  - `job.cancelled` / `job.deleted` → `_removeJob`
  - `job.reassigned` → 按 `from/toAssigneeId` 判归属：我是原负责人→移除；涉及我→重拉；无关→忽略（事件为全量广播）；字段全缺→保守重拉
  - 其余 → `_scheduleRefresh()`（300ms 防抖 + in-flight 排队）
- `connection` 流：首连不重复拉；**断线重连 → 补拉一次**（事件不落库，补偿必须靠重拉）
- 卡片点击分流（P22）：`myStatus == completed` → `/job/{id}/delivery`（發送維修單）；其余 → `/job/{id}` 详情

## 4. 校验与规则

| 项 | 规则 | 位置 |
|---|---|---|
| staffId 注入 | 会话建立时由 app.dart 同步；未登录为 null（服务端返回空列表，路由层已挡） | `repo.staffId` |
| 自操作去重 | `isRecentLocalOp(jobId)`：本机写操作后短时窗内的回声事件不弹通知 | `_recentLocalOps` |
| 已完成保留 | `_completedCache` 进程内保留当天完工单，与 OPEN 列表合并广播 | `fetchTodayJobs`/`_markCompleted` |
| 换号隔离 | `clearLocalState()`：清缓存/保留列表/防抖（AuthBloc 失效时由 app.dart 调） | `clearLocalState` |
| 推送过滤 | 服务端不按 assigneeId 分房间（全量广播）——客户端按 staffId 判归属 | TODO(push) 服务端待改 |

## 5. 测试覆盖

| 文件 | 要点 |
|---|---|
| `api_jobs_repository_event_test.dart` | reassigned 按 from/to 判归属（转给我→重拉、原负责人→重拉、无关→忽略）；重连补拉一次、首连不重拉 |
| `today_jobs_filter_test.dart` | 分类筛选 |
| `job_card_test.dart` | 卡片字段（createStaff 等） |

## 6. 边界与待办

- `/jobs` **只回 OPEN**（`status` 参数还有 CLOSED/FINISHED 未用）——已完成单靠 `_completedCache` 进程内保留，重启后以服务端为准（P22 绿卡依赖此合并）
- **完工走 `staff-status {status:COMPLETED}`**：后端按此判断该单是否走完并自行处理完工（可能校验维修记录是否齐，拒绝时 403102 上抛）；`PATCH /jobs/{jobNo}/status` 仍是 Web 调试专用不碰。维修单数据 `record.submit` 仍未实现——提交的是完工信号而非维修内容
- 服务端 TODO：事件按 staffId 分房间投递；建单人已下发为 `createdByName`
- `job.updated` 回声：本机写操作产生的事件靠 `isRecentLocalOp` 抑制提示，非数据问题
