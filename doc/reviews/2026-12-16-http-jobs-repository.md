# 代码审查报告

- **日期**: 2026-12-16 11:40
- **审查者**: Cascade (AI)
- **结论**: 通过
- **风险等级**: 低

## 变更文件

| 文件 | 变更 |
|------|------|
| `lib/features/today_jobs/data/repositories/http_jobs_repository.dart` | 新增 183 行：真实后端实现 |
| `lib/app/di.dart` | JobsRepository 装配切换（MOCK_JOBS 回退） |
| `lib/features/sync/bloc/sync_bloc.dart` | /sync/batch 请求体对齐后端契约 |
| `lib/features/sync/domain/entities/sync_operation.dart` | 新增 `SyncOpType.wireName` 扩展 |
| `lib/shared/network/api_client.dart` | 新增 `patch()` 方法 |
| `lib/shared/network/api_config.dart` | 默认 baseUrl 修正为 `/api`（去掉 `/health` 尾巴） |

## 变更概述

接入后端真实接口调试今日 Call 列表：`GET /jobs/today` 拉取 + `JobDetail`→`Job` 实体映射；状态迁移走 `POST /sync/batch`（opId 幂等、逐条结果码校验）；完工走 `PATCH /jobs/{id}/status`；同步修正 SyncBloc 请求体字段（ops→operations、clientTime→clientTs、type 用线名、jobId 入 payload）。已实测后端返回 11 条真实工单、结构吻合。

## 审查详情

### 🚨 严重问题（必须修复）

无。

### ⚠️ 建议修改（强烈建议）

无。

### 💡 优化建议（可选改进）

| # | 文件 | 行号 | 建议内容 |
|---|------|------|----------|
| 1 | `http_jobs_repository.dart` | `_syncOp` | op type 用字面量 `'job.depart'`，与 `SyncOpType.wireName` 存在重复映射；跨 feature import 不理想可暂不收敛，后续抽共享 wire-name 常量 |
| 2 | `api_config.dart` | L4-5 | 注释「Android 模拟器 10.0.2.2 指向宿主机」已与现值不符（两端同为局域网 IP），注释可更新 |
| 3 | `docs/api-reference.md` | — | 后端契约文档尚未 `git add`，建议入库便于团队对照 |
| 4 | `http_jobs_repository.dart` | `serviceTime` | `maintenanceAt` 以 `toIso8601String()` 原始格式入库字段；若详情页直接展示可考虑改 `yyyy-MM-dd HH:mm` |

## 总结

真实数据链路已打通且留 MOCK 回退开关；逐条结果码处理、信封剥取、错误收敛均符合既有架构。可以提交。
