# orders - 工單 tab（feature/orders）

> 底部导航「工單」：最近 10 张已完成维修单列表 + 唯读详情（READ ONLY）。
> PRD P25–P26；路由 `/orders`、`/orders/sheet/:sheetNo`（orders shell 分支内 push）。

## 1. 总览

```
/orders        → OrdersPage：最近 10 单（新→旧）
                 每卡：SR 編號 + d/M/yyyy (EEE) + 到場/離場時間 + 客戶名稱
/orders/sheet/:sheetNo → OrderSheetPage：READ ONLY 蓝标
                 设备卡（型号/SN/5 問題欄）+ 特別費用 + 簽署資料，无任何编辑按钮
```

## 2. 文件清单

| 层 | 文件 | 职责 |
|---|---|---|
| domain | `domain/entities/{repair_sheet,sheet_hardware}.dart` | 维修单实体（SR no、到离场时间、签名人、费用、硬件列表） |
| domain | `domain/repositories/orders_repository.dart` | `fetchRecentSheets(limit) / fetchSheet(sheetNo)` |
| data | `data/repositories/fake_orders_repository.dart` | 10 张 SR 种子单 |
| bloc | `bloc/orders_cubit.dart` | 列表加载态 |
| view | `views/orders_page.dart` `order_sheet_page.dart` | 列表 + 唯读详情 |

## 3. 流程·状态机

- Cubit：`OrdersInitial → Loading → Ready(sheets) | Failed(failure)`
- 详情页按 `sheetNo` 直接 repo 取（无单独 cubit）

## 4. 校验与规则

| 项 | 规则 | 位置 |
|---|---|---|
| 唯读 | 详情页无任何编辑/保存/重签控件（PRD 硬要求） | order_sheet_page |
| 日期星期 | `d/M/yyyy (EEE)`，依赖 `intl` 初始化（main.dart 已 `initializeDateFormatting`） | 列表卡 |

## 5. 测试覆盖

| 文件 | 要点 |
|---|---|
| — | 待补（fake 数据期，页面级测试未写） |

## 6. 边界与待办

- **数据源是 fake**：`GET /sheets/recent` 服务端未实现（TODO 标注于 repo）；
  接 API 时写 `ApiOrdersRepository`，接口层不变
- 与 P23「選擇以往維修單」的 `pastSheets` 是不同数据源——delivery 按 srNo 补发，
  orders 按 sheetNo 唯读展示
