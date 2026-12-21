# signature + delivery - 签署、提交与交付（feature/signature + feature/delivery）

> 预览 → 客户签署（100m 围栏）→ 提交 → 回今日 Call → 發送維修單
> （JPG/WhatsApp/Email/时效 QR + 以往单据补发）。PRD P20–P24；
> 路由 `/job/:id/repair/preview`、`/job/:id/repair/sign`、`/job/:id/delivery`。
> 契约：`app-api-guide-new.md` §4-5；JPG 服务端渲染。

## 1. 总览

```
repair 儲存 → /preview「世通系統 - 臨時維修工作單」
              （设备卡全 5 問題栏、无缩图；底部特别费用）
   → /sign「客戶簽署確認」：負責人姓名 + 崗位 + 請在框內簽署（三必填）
      GeofenceCubit watch() 实时校验 ≤100m；超界警告 + 「確認提交」禁用
   → SubmitBloc：提交 → 每台草稿硬件转 RepairRecord（shopCode keyed）→ 清草稿
   → context.go('/') 回今日 Call（绿色已完成卡，P22）
   → 点已完成卡 → /delivery「發送本次維修單」：
     JPG 下載 / WhatsApp share / Email / QR Code（有效期 30min + 倒计时 + 重新產生）
     「發送以往維修單」→ 選擇以往維修單清单 → 按 jpgUrl 补发
```

## 2. 文件清单

| 层 | 文件 | 职责 |
|---|---|---|
| signature/bloc | `bloc/submit_bloc.dart` | 提交编排：签名+费用+草稿 → API → `CompletedRecordsStore` → 清草稿 |
| signature/view | `views/preview_page.dart` | P20 预览（5 問題栏复用 `shopRecordField*` 键） |
| signature/view | `views/signature_page.dart` | P21 三必填 + signature pad + 围栏警告 + 清除重簽/確認提交 |
| delivery/domain | `domain/repositories/delivery_repository.dart` | `DeliveryInfo`：`jpgUrl/qr*`、`pastSheets: PastSheet{sheetNo,jpgUrl}` |
| delivery/data | `data/repositories/fake_delivery_repository.dart` | MOCK：3 张历史单（SR300009 等）；真实 repo 未写 |
| delivery/bloc | `bloc/delivery_bloc.dart` | QR 签发/过期/重发状态 |
| delivery/view | `views/delivery_page.dart` | P23 分区（本次/以往）+ QR 倒计时 |
| shop/domain | `shop/domain/repositories/completed_records_store.dart` | 完工记录按 shopCode 存取（供 shop records 页消费） |

## 3. 流程·状态机

- SubmitBloc（ctor 收 `Job` + records store + logger）：`SubmitRequested` →
  每台 `DraftHardware` → `RepairRecord{srNo: SR-<jobNo>, sn, model, 5 問題栏}` →
  store.add(shopCode, record) → 清草稿 → `SubmitSuccess`
- QR：签发 → `expiresAt`；UI 每秒刷新倒计时；过期 → 「重新生成 QR Code」
- 签署 geofence：watch 流 + 提交时 `current()` 复核（与 P06 同标准 ≤100m）

## 4. 校验与规则

| 项 | 规则 | 位置 |
|---|---|---|
| 签署三必填 | 負責人姓名 + 崗位 + 签名（pad 非空） | signature_page |
| 围栏 | >100m → 警告「目前位於店舖 100 米範圍外，無法進行客戶簽署提交」+ 禁用提交 | GeofenceCubit |
| QR 时效 | 30min（`ttlSec:1800`）；过期必须重新產生 | delivery_bloc |
| 交付格式 | 一律 JPG（服务端渲染紧凑排版，P24 客户端只消费 `jpgUrl`） | repository |

### 错误码 → App 行为

| 码 | HTTP | 含义 | App 行为 |
|---|---|---|---|
| `403101` | 403 | 提交时超围栏（服务端开启时） | 提示返回 100m 内 |
| `409100` | 409 | 幂等冲突 | 视为已同步 |

## 5. 测试覆盖

| 文件 | 要点 |
|---|---|
| `../features/signature/*_test.dart` | SubmitBloc：草稿→记录转换、清草稿、records 落 store |
| `../features/delivery/*_test.dart` | QR 过期/重发 |

## 6. 边界与待办

- `SR-{jobNo}` 是**单号占位**——正式 SR 号由服务端生成（records 端点未实现）
- `pastSheets` 当前 fake；`ApiDeliveryRepository` 未写（`/records/{srNo}/jpg`、
  `/records/{srNo}/qr`、`/records/{srNo}/send` 待接）
- WhatsApp 走客户端 `whatsapp://`/`share_plus`，不经后端；Email 走 `/records/{srNo}/send`
- 提交成功后回到 `/` 而非直达交付页（PRD 流程：先看到已完成卡再点进發送單）
