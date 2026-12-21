# 功能模块文档（docs/feature/）

> 每个功能模块一份文档：做什么、怎么实现、做了什么校验、怎么测试、还有什么没做完。
> 读者：接手的开发者，以及维护本仓库的 AI agent —— **改模块前读对应文档，改完同步更新它**。

## 写作规范

1. **一模块一文**，文件名 = `lib/features/<dir>` 目录名（`today_jobs` → `today-jobs.md`）。
2. 新文档从 `_template.md` 复制骨架；固定六节：**总览 / 文件清单 / 流程·状态机 / 校验与规则 / 测试覆盖 / 边界与待办**。没有的节写 `—`，不要删节。
3. **只写事实**：状态名、错误码、路由、接口路径以代码为准，引用 PRD/接口文档时标注 §号与文件名。
4. 不粘贴大段代码——贴关键签名、枚举、状态流转图（ASCII）。细节看源码。
5. **待办/未实现要显式标注** `TODO` / `MOCK` / `服务端未实现`，并写清前端当前兜底行为。
6. 改流程、错误码、状态机、接口契约时**必须同步文档**；文档过时会误导后续所有改动。
7. PRD 页面号（P01–P26）标在总览里，便于对照 `docs/seito_licence_app_prd_v2.md`。

## 模块索引

| 模块 | 文档 | PRD 页面 | 一句话 |
|---|---|---|---|
| auth | [auth.md](auth.md) | P01–P03 | OTP 两步登录、单设备会话、互踢/过期闭环 |
| today_jobs | [today-jobs.md](today-jobs.md) | P04 | 今日 Call 列表、实时事件刷新、已完成卡保留 |
| job_detail | [job-detail.md](job-detail.md) | P05 | 工单详情只读页 + 出发/到场入口 |
| arrival | [arrival.md](arrival.md) | P06 | 出发/到场确认、100m 地理围栏、定位通道 |
| shop | [shop.md](shop.md) | P07–P11 | 店铺硬件、SN 反查、维修记录、零件搜索 |
| repair | [repair.md](repair.md) | P12–P19 | 维修草稿：硬件清单、费用、拍照、问题、借机/零件 |
| signature + delivery | [signature-delivery.md](signature-delivery.md) | P20–P24 | 预览、签署（围栏校验）、提交、JPG/QR 交付 |
| orders | [orders.md](orders.md) | P25–P26 | 底部「工單」tab：最近 10 单 + 唯读详情 |
| notifications | [notifications.md](notifications.md) | — | 推送事件 → 通知中心、自操作去重 |
| sync | [sync.md](sync.md) | — | outbox 离线补传框架（服务端 /sync/batch 已停用，见待办） |

共享基础设施（定位通道、i18n、主题、网络层、日志）散在各模块文档的"文件清单"里引用；横向约定见根目录 `01-architecture.md` ~ `08-error-code-i18n.md`。

## 维护检查清单（人或 AI 通用）

改完一个模块后自问：

- [ ] 状态机/事件有变？→ 更新流程节
- [ ] 新增/映射了服务端错误码？→ 更新校验节 + `08-error-code-i18n.md`
- [ ] 新接口或字段？→ 更新文件清单 + `03-api-contract.md` / `app-api-guide-new.md`
- [ ] 加了测试？→ 更新测试覆盖节
- [ ] 留了新 TODO/MOCK？→ 写进边界与待办
