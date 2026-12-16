# 04 - 数据库字段映射（App 模型 ↔ Licence li_* 表）

> 依据 `docs/LI.xml` / `docs/LIC.xml` 的表结构；截图确认但 xml 未含的表见 `docs/LIC-supplement.xml`。
> 状态：**骨架**。field 级映射待 Licence 数据字典（rename.txt：「稍后提供更多 licence 相关资料」）到位后逐行确认，标 `TBD` 的不得臆造。
> 原则：mobile-api 只读/写既有 `li_*`/`mn_*` 业务表；App 自有数据一律进新增 `mobile_*` 表，不侵入旧表。

## 1. 表用途速查（与本项目相关者）

| 表 | 用途 | App 对应 |
|---|---|---|
| `mn_staff` | 员工主档（code char(7) 主键、name1/name2、dept/post char(3)、email） | staff 信息、OTP 登录（code→email）、顶栏姓名 |
| `mn_department` | 部门字典（code char(3)、desc1 英、desc2 中、department_head→mn_staff.code、department_email） | dept 码显示名；维修部 = `SRV`（截图已确认，见 `LIC-supplement.xml`） |
| `mn_position` | 职位字典（code char(3)、desc1 英、desc2 中） | post 码显示名（截图已确认，见 `LIC-supplement.xml`） |
| `mn_api_user` | API 用户 | 移动端服务账号（如需） |
| `li_job_order` / `li_job_order_item` / `li_job_order_file` | 工单头/明细/附件 | 今日 Call 卡片、P05 详情 |
| `li_service_record` | 维修单头（SR/RM 号） | 提交、P25 列表、P26 详情 |
| `li_service_record_problem` | 维修单 5 问题栏 | problem/problemSet/cause/solution/remark |
| `li_service_record_part` | 维修单用件 | 已选零件 |
| `li_service_record_serviceman` | 维修员关联 | 到場/離場人员、负责员工 |
| `li_service_record_attachment` | 维修单附件 | 相片、签名图挂接 |
| `li_service_record_onloan_lend` / `_onloan_ret` | 借机借出/归还 | P14/P19 借机流程 |
| `li_service_record_inhouse_col` / `_inhouse_ret` / `_se_part_col` / `_se_part_use` | 收回/SE 用件 | 收回客人機器、Seito Equipment |
| `li_client` | 客户/店舖主档（code 6 位主键、name1/name2、tel、type、status） | 店舖名、地址、聯絡 |
| `li_client_contact` | 客户聯絡人 | P05 聯絡人/電話 |
| `li_client_hardware` | 店舖登记设备 | P07 硬件清单 |
| `li_model` / `li_model_ma` | 设备型号 / 保养范围 | 型号名、「人工及零件/只包人工」标签 |
| `li_equipment_type` / `li_equipment_type_item` | 设备分类 | P07 分类名（輕觸電腦/廳面印機…） |
| `li_brand` | 品牌 | 型号副信息 |
| `li_part` / `li_part_item` | 零件主档/明细 | P10/P19 零件搜索、最少存量 |
| `li_problem_set` / `li_problem_set_item` | Problem set 字典 | P18 下拉源 |
| `li_problem_cause` / `li_problem_group(_item)` | 原因字典 | P18 下拉源 |
| `li_item` / `li_item_status_history` | 单件设备（SN 级）及状态史 | SN 反查、`SEITO_EQUIPMENT` 判定 |
| `li_seito_serial` / `li_scan_serial` | Seito SN 主档/扫描记录 | 扫码识 SN、借机关联 |
| `li_client_dn` / `li_client_dn_item` | 送货单 | 送貨單號碼校验 |
| `li_mobile_device` / `li_mobile_device_enroll` | （既有）移动设备登记 | device 绑定可复用或对齐 |
| `li_mobile_config` / `li_mobile_audit_log` | （既有）移动端配置/审计 | 审计落库可复用 |
| `li_sign_io` | 签署 IO | 签名图/簽署记录 |
| `li_generate_number` | 单号发号器 | SR 号生成（**必须走既有发号逻辑**，不可自造） |

## 2. 映射骨架（TBD 待数据字典）

### Job（App）← li_job_order + li_job_order_item + li_client

| App 字段 | 候选来源 | 状态 |
|---|---|---|
| jobNo `2610-01024` | `li_job_order` 编号列 | TBD（编号格式待确认） |
| shop.name | `li_client.name1`/`name2` | TBD |
| shop.address | `li_client` 地址列 | TBD（xml 未展开） |
| shop.lat/lng | ?（可能无坐标列，需新增或 geocode） | **风险：li_client 可能无经纬度** |
| category 5色 | 组合判定：urgent 标记 + 保养(`li_model_ma`/warranty) + expected_arrive 日期 | TBD |
| expectedArriveAt | `li_job_order(_item)` 预订时间列 | TBD |
| myStatus | 不直接落 li_*；由 mobile 事件流重建或映射既有状态列 | TBD |

### ServiceRecord ← li_service_record + 子表

| App 字段 | 候选来源 | 状态 |
|---|---|---|
| srNo `SR300011` / `RM` | `li_service_record` 编号 + `li_generate_number` 发号 | TBD |
| 5 问题栏 | `li_service_record_problem` 五列 | TBD |
| photos | `li_service_record_attachment`（file 存对象存储/bytea 待定） | TBD |
| signature | `li_sign_io` | TBD |
| fees 特別費用 | ?（待查 li_service_record 费用列或单独费用表） | **风险：费用归属表待确认** |
| parts | `li_service_record_part` ← `li_part` | TBD |
| loan | `li_service_record_onloan_lend`/`_ret` | TBD |

### 新增 mobile_* 表（App 侧独有，后端建）

`mobile_session(staff_code char(7) → mn_staff.code, device_id, access_token_hash, expires_at, revoked)`、
`sync_operation(op_id PK, device_id, type, payload, client_ts, result, created_at)`、
`push_token(device_id, channel, token, region)`、`qr_token(token_hash, sr_no, expires_at)`、
`photo_blob(photo_id, ref, bytes|uri)`、`mobile_audit_log`（或用既有 `li_mobile_audit_log`）。

## 3. 待 Licence 团队确认清单

0. ~~部门/职位字典~~：`mn_department`、`mn_position` 均已确认（code→desc1 英/desc2 中，SRV=維修部）；`Staff` 以 `deptDesc`/`postDesc`（`shared/domain/bilingual_desc.dart`，desc1+desc2 同传、UI 按语言选）承接后端 join 结果。后续 `li_*` 字典字段沿用 `BilingualDesc`

1. `li_job_order` 的「工作類型=現場支援」「狀態=開放中」「指派員工」对应列
2. `li_client` 有无经纬度/地区列（决定 geofence 与 region 字段来源）
3. SR/RM 发号规则在 `li_generate_number` 的用法
4. 特別費用（運輸費/借機費…）落哪张表
5. `li_item`/`li_seito_serial` 中 `SEITO_EQUIPMENT` 状态的取值约定
6. 相片/签名既有存储方式（文件系统路径列 or bytea）
