# shop - 店铺、硬件与维修记录（feature/shop）

> 店铺页四 tab：硬件清单、SN 反查、维修记录、零件搜索。
> PRD P07–P11；路由 `/job/:id/shop` 及子页 `sn/parts/records/record/:recordId`。
> 契约：`app-api-guide-new.md` §6-7。

## 1. 总览

```
/shop         → ShopHardwareBloc → GET /shops/{shopCode}/hardware?limit=100（真实端点）
/shop/sn      → SnSearchBloc → GET /hardware/{sn}（真实端点：
              一次返回设备+最近5条records；本地已提交记录排最前）
/shop/records → ShopRecordsBloc → GET /shops/{shopCode}/records?limit=50（真实端点；
              本地已提交记录排最前）
/shop/record/:recordId → RecordDetailCubit → _recordCache（记录响应缓存）
              → CompletedRecordsStore 详情
/shop/parts   → PartsSearchBloc → GET /parts?kw=&sort=（&modelCode= 按型号；真实端点）
P05/P06 打开  → ResolveJobShopLocation → GET /shops/{shopCode}/location（§7.2.1；
              服务端缓存 geocode，GCJ-02→WGS-84 回转后进 job.shopLat/Lng）
```

## 2. 文件清单

| 层 | 文件 | 职责 |
|---|---|---|
| domain | `domain/repositories/shop_repository.dart` | hardware/by-sn/records/parts/location 接口 |
| domain | `domain/entities/shop_location.dart` + `domain/usecases/resolve_job_shop_location.dart` | 门店坐标实体 + P05/P06 打开时补齐（3s 超时降级） |
| domain | `domain/repositories/completed_records_store.dart` | 本地已完成维修记录（shopCode keyed） |
| data | `data/repositories/api_shop_repository.dart` | 真实端点；SN/店铺记录缓存进 `_recordCache`；本地提交记录前置合并 |
| data | `data/stores/in_memory_completed_records_store.dart` | 进程内实现 |
| bloc | `bloc/shop_hardware_bloc.dart` `sn_search_bloc.dart` `shop_records_bloc.dart` `parts_search_bloc.dart` `record_detail_cubit.dart` | 各 tab 加载态 |
| view | `views/*.dart` `sn_search_page.dart` | 相机扫码（postFrameCallback 回填，防布局期 setState 断返回键） |

## 3. 流程·状态机

- `fetchShopHardware`：映射 equipmentType/model/equipmentStatus
  （`SEITO_EQUIPMENT`→seito）/warranty（`currentWarranty*` 现时值优先于原始值）
- `fetchRecordsBySn`：`GET /hardware/{sn}` → `records[]` 映射
  `srNo→recordId/recordNo`、`repairedAt→repairAt`、`problem→summary`（P09 五
  唯读栏位同响应带出）；结果并入 `_recordCache` 供详情复用（无需再请求）
- `fetchShopRecords`：`GET /shops/{shopCode}/records?limit=50`（默认 10，取上限 50）
  → `records[]` 同一 `_parseRecord` 映射并入 `_recordCache`；404107 归一为本地列表
- `fetchRecordDetail`：`CompletedRecordsStore` +
  `_recordCache` → 无记录返回空态（**不报错**）
- `fetchShopLocation`：`GET /shops/{shopCode}/location`（§7.2.1）→ 404107
  归一 null；`coordSystem=GCJ02` 时 `gcj02ToWgs84` 回转（差值法 ~米级误差），
  上层的围栏/距离一律在 WGS-84 域算
- SubmitBloc 提交时把草稿硬件转为 `RepairRecord` 写入此 store → 本页即时可见

## 4. 校验与规则

| 项 | 规则 | 位置 |
|---|---|---|
| 错误语义 | 未实现端点不再抛 `UnsupportedError`（曾导致误报"网络不可用"）；真网络错误才映射 `FailureCode.network` | ApiShopRepository |
| SN 不存在 | `404101` → 「查無此 SN」 | sn_search |
| records 空 | `records: []` = 设备存在无记录（非错误）→ 「暫無記錄」 | records tab |

## 5. 测试覆盖

| 文件 | 要点 |
|---|---|
| `api_shop_repository_test.dart` | 2 参构造 `(api, records)`；hardware/parts 真实端点映射；by-sn 映射 / 404101 空态 / 详情缓存复用 / 本地记录前置合并 |

## 6. 边界与待办

- **记录写端点未实现**（`record.submit`）：P08/P11 已读真实端点，
  但本地已提交记录仍是进程内 `CompletedRecordsStore`——**重启即丢**；
  等写端点落地后远端为主、本地占位去重
- **合并去重约束**：本地占位单 `recordNo='SR-{jobNo}'`、`recordId='local-*'`，
  与远端真 SR 号（`SR300005`）主键体系不同——去重**不能用 recordNo**；
  契约需约定映射字段（远端回带 `jobId`，或客户端以 sn+jobId 推导），
  命中后丢弃本地占位以远端为准（详见 `api_shop_repository` TODO）
- 扫 SN 相机回调的 setState 必须经 `addPostFrameCallback`（布局期同步
  setState 会让返回键失效——sn_search_page 有注释）
