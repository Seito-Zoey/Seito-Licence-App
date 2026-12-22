# repair - 维修填报（feature/repair）

> 维修草稿流：已维修硬件清单、特别费用、送货单号；新增硬件（扫码识别）；
> 机器维修三 tab（相片/问题/借机或零件）。PRD P12–P19；
> 路由 `/job/:id/repair`（ShellRoute 共享 `RepairDraftBloc`）+ `add` + `hw/:hwId`。

## 1. 总览

```
/job/:id/repair          → RepairPage：硬件卡（綠已完成/紅未完成）+ 虚线「+ 加入另一件硬件」
                           + 特別費用（5 类别）+ 送貨單號碼 + 儲存 → /preview
    └─ repair/add        → AddHardwarePage：相簿/相机取条码 → 识别 SN/型号/设备状态
                           → 儲存到硬件清單（预置「未完成」）
                           → equipmentStatus=SEITO_EQUIPMENT → 专用弹窗：
                             收回借機（入库+自动生成归还记录）/ 開始維修暫借機
    └─ repair/hw/:hwId   → HardwareWorkPage「機器維修」<上一頁：
                           [相片] 4 独立卡（機器*/維修前/維修後*/備註）编号缩图 + 新增相片模态
                           [問題] 5 栏 + 儲存返回
                           [借機或零件] 增加零件/增加借機(Seito→替換)/收回客人機器 + 已選零件 + 儲存
                           底部：取消維修 / 維修完成（必須: 機器+維修後相片 → 校验后 pop 回清单）
```

## 2. 文件清单

| 层 | 文件 | 职责 |
|---|---|---|
| domain | `domain/repositories/draft_store.dart` | 草稿持久化接口（硬件/费用/送货单号/签署人/startedAt） |
| domain | `domain/entities/draft_hardware.dart` | 硬件草稿：photos(machine/before/after/note)、5 问题栏、parts、loan、note、finished |
| data | `data/stores/in_memory_draft_store.dart` | 进程内草稿（jobId keyed） |
| bloc | `bloc/repair_draft_{bloc,event,state}.dart` | 草稿编排：硬件增删改、费用、note、finish 校验、notice 瞬态 |
| view | `views/repair_page.dart` | P12 总览（`DraftHardwareCard` 状态标签、`DashedBorderCard`、`FeeCategory` 五类） |
| view | `views/add_hardware_page.dart` | P13-14 扫码/识别/Seito 流程 |
| view | `views/hardware_work_page.dart` | P15-19 三 tab + 相片模态/长按删除/自动返回 |
| shared | `shared/widgets/dashed_border_card.dart` | 虚线红框卡片（P12/P19 复用） |

## 3. 流程·状态机

- 主要事件：`RepairHardwareAdded(takeBackLend)` / `RepairHardwareFinishRequested` /
  `RepairNoteSaved` / `RepairDeliveryNoteChanged` / `RepairFeeAdded/Removed` / `RepairPhoto*` / `RepairProblem*` / `RepairPart*`
- `RepairHardwareFinishRequested` → 校验必拍项（machine+after）不齐 → notice 瞬态（停留提示）；齐 → `finished=true` → 页面 pop 回清单
- Seito `takeBackLend` → 入库 finished + 自动生成一条已归还借机记录
- 草稿跨页共享：ShellRoute 单例 bloc → 离开 repair 子树释放

## 4. 校验与规则

| 项 | 规则 | 位置 |
|---|---|---|
| 完成前置 | 「機器」+「維修後」相片必填（PRD `*必需輸入`） | Bloc 校验 → notice |
| 状态标签 | finished → 綠「已完成」；否则紅「未完成」（默认未完成） | `DraftHardwareCard` |
| 照片分类 | 4 类枚举 `PhotoCategory.machine/before/after/note`；第 4 类是備註不是备件 | entity |
| 删除 | 缩图长按 → 确认弹窗（PRD 文案） | work page |
| 文字備註 | `hw.note` 独立字段（≠问题栏 remark），「儲存備註」保存 | `RepairNoteSaved` |

## 5. 测试覆盖

| 文件 | 要点 |
|---|---|
| `../features/repair/*_test.dart` | 草稿事件、finish 校验、Seito 流程 |

## 6. 边界与待办

- 草稿为**进程内**（InMemoryDraftStore）——杀进程丢草稿；持久化/断点续传待做
- 条码识别：`flutter_zxing`（zxing-cpp）+ `image_picker`；相册图走 `barcode_photo_analyzer`（整图 → OCR 读 SN 明文 → 内存切块 → 放大切块），白条码黑底铭牌靠 `tryInvert`
- 收回借机生成的归还记录为本地占位——正式记录需服务端 records 端点（见 shop.md）
