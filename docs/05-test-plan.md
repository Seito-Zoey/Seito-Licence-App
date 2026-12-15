# 05 - 测试计划

> 原则：业务逻辑 TDD（先写失败测试）；迁移表穷举；修 bug 必有回归用例。

## 1. 测试分层

| 层 | 范围 | 工具 |
|---|---|---|
| 单元 | domain（实体、状态机、Guard 计算）、utils（haversine、GCJ-02 转换、分类器） | `test` + `fake_async` |
| Bloc | 每个 Bloc 的 event→state 序列、Guard 拒绝路径、重要事件日志 | `bloc_test` + `mocktail`（mock repository） |
| 存储/同步 | drift DAO、outbox 出队顺序、幂等重发、retry 退避 | `bloc_test`/`test` + 内存 sqlite |
| Widget | 关键卡片（5 色 JobCard）、按钮灰态、警告弹窗 | `flutter_test` |
| 集成 | 登录→拉单→到場→维修→签署→同步全链路（打桩后端） | `integration_test` |
| 契约 | 信封解析、错误码分支、batch 部分失败 | `test`（对 api_client） |

## 2. 必测清单（按风险）

- **状态机穷举**：3 张迁移表每个 (status × action) 组合一条用例；非法迁移断言抛 `IllegalTransition`
- **围栏**：distance=99.9/100/100.1 边界；accuracy 差时 UI 显示「定位中」而非误锁；服务端 reject → op 置 failed
- **离线**：断网完成整单 → outbox 有 N 条 → 恢复网络后 FIFO 全部 synced；中途杀进程 → outbox 不丢；同 opId 重发服务端不重复写单
- **互踢/02:00**：模拟 401101/401102 → 跳对应页面且 drift 草稿仍在
- **预订冲突**：构造 ≤60min 工单 → depart 弹警告；确认/取消两路径
- **转派**：推送 `job.reassigned` → 卡片置灰，草稿保留只读
- **相片**：扫码/拍照→压缩→photoId 回执；上传失败单张重试不阻塞其他
- **QR**：过期 (exp 到点) → 「重新生成」可用

## 3. 回归与命名

- bug 修复必须先写 `test/regression/BUG-xxx_<desc>_test.dart` 复现，再改实现
- 覆盖率门禁（建议）：domain ≥90%、bloc ≥80%、整体 ≥70%（CI 起步值，逐步上调）

## 4. 设备/环境矩阵

| 项 | 覆盖 |
|---|---|
| 系统 | Android（GMS）、Android（无 GMS，内地预留）、iOS |
| 地图 | Google/WGS-84、高德/GCJ-02（坐标转换偏移用例） |
| 网络 | 在线 / 弱网 / 全程离线 / 提交中途断网 |
| 时区 | HKT（02:00 边界用例必须用 fake clock 跑） |

## 5. 提交前必跑

```bash
flutter gen-l10n && flutter analyze --fatal-warnings && bloc lint . && flutter test --coverage
```
