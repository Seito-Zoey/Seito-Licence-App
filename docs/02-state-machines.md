# 02 - 状态机设计（State Machines）

> 实现方式：纯 Dart 迁移表（`Map<Status, Map<Action, Status>>`），放 `domain/state_machine/`，
> 不引第三方 FSM 库。非法迁移抛 `IllegalTransition` 异常并记审计日志。
> 测试要求：`bloc_test` 穷举全表（合法迁移全通过 + 非法迁移全抛错）。

## 1. 工单主状态机 `JobStatus`（features/job_detail + today_jobs 共用）

对应 PRD「今日 Call → 前往 → 到場 → 维修 → 签署 → 完成」主流程。

| 当前状态 | 动作 Action | 下一状态 | Guard / 说明 |
|---|---|---|---|
| pending | depart（我現在過去；PATCH 带本机 lat/lng 预留字段，取不到定位则缺省） | enRoute | **硬 Guard：名下已有在途工单 → 阻断**（`JobDetailBlocked`）；软 Guard：名下有 ≤60min 内开始的预订工单且本单非该单 → 先弹警告，确认后继续；均由 Bloc 计算 |
| enRoute | cancelDepart（再点一次取消前往） | pending | — |
| pending / enRoute | arrive（我已到場） | onSite | **硬 Guard：GPS ≤100m**（客户端实时算 + 服务端复核）+ **名下已有在途工单 → 阻断**（`ArrivalBlocked`）；离线可执行，入 outbox。pending 入场由客户端组合 `depart`+`arrive` 两个 PATCH（服务端无 `PENDING→ON_SITE` 边） |
| onSite | cancelArrive（再點擊取消到達） | enRoute | PRD P06「再次點擊取消回到原狀態」；入口在 P06 到场页与 P05 详情页（onSite 底栏次按钮） |
| onSite | startRepair | repairing | — |
| repairing | sign（前往签署页） | awaitingSign | Guard：存在 ≥1 件硬件且其必需相片（機器/維修後）齐备 |
| awaitingSign | submit（確認提交） | completed | **硬 Guard：GPS ≤100m** + 签名非空 + 负责人姓名/岗位非空；`PATCH staff-status COMPLETED` 后端判完工 |
| awaitingSign | backToRepair（返回修改） | repairing | — |
| pending/enRoute/onSite/repairing/awaitingSign | serverRemove（推送：转派/删除） | removedByServer | 服务端事件驱动；本地草稿保留只读，卡片置灰 |
| completed | —（终态） | — | 卡片转绿，进入「工單」tab |
| removedByServer | —（终态） | — | — |

**非线性说明**：`depart` 非必经（PRD：非强制性），pending 可直接 arrive——P05 详情页 pending 底栏提供「到場確認」入口进 P06；确认到场时 `ArrivalBloc` 对 pending 单先调 `depart` 再调 `arrive`（组合两个合法边，`departedAt≈arrivedAt`）。**一人一单**：同一员工名下同时只允许一张「进行中」工单（enRoute/onSite/repairing/awaitingSign）——`JobDetailBloc`（depart）与 `ArrivalBloc`（arrive）提交前用 `findActiveJobs(fetchTodayJobs(), excludingJobId:)` 实时预检，命中即阻断弹窗（`JobDetailBlocked` / `ArrivalBlocked`，可跳转在途单详情），不进迁移表；服务端暂无此约束（`staffStatusPatch` 只校验单工单迁移），双设备同时操作 / 后台改派可绕过，二期应在服务端兜底，届时前端把对应 4xx 映射到同一句「已有進行中的工單」收尾。

## 2. 硬件维修状态机 `HardwareRepairStatus`（features/repair）

| 当前状态 | 动作 | 下一状态 | 说明 |
|---|---|---|---|
| added（扫码/手动加入） | editPhotos / editProblem / editParts | added | 编辑不改变状态，只改草稿字段 |
| added | markReady | ready | Guard：機器 + 維修後相片 ≥1 张（PRD `*必需輸入`） |
| ready | editPhotos / editProblem / editParts | ready | — |
| ready | invalidate（删光必需相片） | added | 回到未完成（红标） |
| added / ready | removeHardware（从清单移除） | —（删除） | 需确认弹窗 |

UI 映射：`added`=红色「未完成」，`ready`=绿色「已完成」（P12 清单角标）。

## 3. 借机状态机 `LoanStatus`（features/repair · P14/P19）

仅当硬件状态识别为 `Seito Equipment`（公司借机）时启用。

| 当前状态 | 动作 | 下一状态 | 说明 |
|---|---|---|---|
| onLoan（在借中） | collectBack（是否需要收回借機→是） | collected | 收回客人处的公司借机 |
| onLoan | repairOnLoan（開始維修暫借機） | repairing | 按钮文案变「替換另一台借機」 |
| repairing | replaceLoan（替換另一台借機） | onLoan | 记录替换历史（旧机收回 + 新机借出） |
| repairing | collectBack | collected | — |
| collected / onLoan | —（终态） | — | — |

并行于硬件状态机：借机的 `repairing` 与硬件 `added/ready` 独立存在，提交时一并上传。

## 4. 记录同步状态机 `SyncStatus`（shared/sync · 每张维修单/outbox op）

| 当前状态 | 动作 | 下一状态 | 说明 |
|---|---|---|---|
| draft（本地编辑中） | enqueue（按下儲存/確認提交） | queued | 写入 outbox 表 |
| queued | upload（SyncEngine 取到） | uploading | — |
| uploading | succeed（服务端 opId 确认） | synced | 服务端返回 SR 号等回填本地 |
| uploading | fail（网络错误/5xx） | queued | retryCount+1，指数退避 |
| uploading | reject（4xx 业务错误，如围栏不过/工单已关闭） | failed | 卡片红标 + 可人工处理（重试或作废），**不自动重试** |
| queued | cancel（用户主动作废） | —（删除） | — |

UI 映射：queued/uploading=黄点「待上传」，synced=绿点，failed=红点。

## 5. 会话状态 `SessionState`（features/auth）

| 状态 | 触发 |
|---|---|
| signedOut | 初始 / 登出 |
| signedIn | Entra + 后端交换成功 |
| kickedByOtherDevice | 401 + `SESSION_REVOKED`（P02：新裝置已登入） |
| expiredAt0200 | token 到期或 401 + `SESSION_EXPIRED`（P03：02:00 提示） |

后三种终态都导向登录页；**均不清 drift 草稿**（PRD：已儲存資料會保留）。

## 6. Guard 汇总

| Guard | 执行方 | 说明 |
|---|---|---|
| geofence100m | 客户端(实时)+服务端(复核) | arrive / submit 两处；服务端不过 → sync reject |
| requiredPhotos | 客户端 Bloc | 機器+維修後 各 ≥1，否则 markReady / sign 不可达 |
| bookingConflict60min | 客户端 Bloc（数据来自快照） | 仅警告，不阻断 |
| oneActiveJob | 客户端 Bloc（depart/arrive 前实时 `fetchTodayJobs`） | 阻断型；先于预订冲突检查。服务端无约束，双设备/后台改派可绕过，二期 `staffStatusPatch` 兜底 |
| signatureComplete | 客户端 Bloc | 姓名+岗位+签名轨迹非空 |
| jobStillMine | 服务端 | 提交时校验工单仍指派该员工，否则 reject + 推送移除 |

## 7. 实现约定

- 每张表一个文件：`domain/state_machine/xxx_state_machine.dart`，含 `transitions` Map + `can()` + `next()`（非法抛 `IllegalTransition`）+ `actionsFrom()`
- Bloc 里事件 handler 先 `machine.can()` 再过 Guard，最后 emit；Guard 失败 emit `XxxGuardRejected` 状态由 UI 画警告，不静默吞掉
- 新增状态/动作必须同 PR 更新：迁移表 + 穷举测试 + 本文档
