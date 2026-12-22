# 04 - 数据库字段映射（App 模型 ↔ Licence li_* 表）

> **数据来源**：
> - `docs/LI.xml` / `docs/LIC.xml` 表结构（**较新版本**，含部分真实库没有的列）
> - **真实库已核对**：`db-pos9-dev-postgre-instance-1...rds.amazonaws.com / seitoLicence`（2026-12-22 查询，265 张 `li_*`/`mn_*` 表）
> - 枚举标签：Licence 演示视频 / 培训 SOP（`Maintenance Department Workflow/Call-Flow-App/doc/需求梳理.md`、《維修部標準工作流程.pdf》）
>
> **原则**：mobile-api 只读/写既有 `li_*`/`mn_*` 业务表；App 自有数据进新增 `mobile_*` 表，不侵入旧表。
> **图例**：✅ 已用真实数据核实；🔶 推断（有数据佐证但未官方确认）；⏳ 待取值；❓ 待确认。

> ⚠️ **Schema 漂移警告**：真实库 schema 比 LI.xml **旧**。真实库中 `li_job_order` 无 `temp_*`/`country`/`contain_sr`/`sr_count`/`client_warranty_type`/服务时段列，`li_client` 无 `name` 列（仅 `name1`/`name2`），`li_service_record` 无 `temp_approval*`/`country`。**mobile-api 应以真实库列为准**，LI.xml 仅作参考。且本 dev 库客户名称已脱敏（`name1`=`name2`=Shop Code，11980 行全部如此），无法验证 name1/name2 的中英分工。

---

## 1. 表用途速查

### 1.1 员工与权限

| 表 | 关键列 | App 对应 |
|---|---|---|
| `mn_staff` | `code` char(7) PK、`password`、`name1`/`name2`、`tel1`/`tel2`、`email`、`dept`/`post` char(3)、`outlet` char(5) | staff 信息、OTP 登录（code→email）、顶栏姓名 |
| `mn_department` | `code` char(3)、`desc1` 英/`desc2` 中、`department_head`→mn_staff | dept 码显示名；维修部 = `SRV`（`LIC-supplement.xml`） |
| `mn_position` | `code` char(3)、`desc1` 英/`desc2` 中 | post 码显示名（`LIC-supplement.xml`） |
| `mn_api_user` | `staff` char(7) PK、`username`、`password`、`suspended` | 移动端服务账号（如需） |

### 1.2 工单（Job Order）

| 表 | 关键列 | App 对应 |
|---|---|---|
| `li_job_order` | `job_number` char(10) PK，详见 §2.1 | 今日 Call 卡片、P05 详情 |
| `li_job_order_item` | `job_number`+`sr_number` | job↔SR 关联 |
| `li_job_order_file` | `job_order_code`+`code` PK、`file_desc`、`file_name` | 工单附件 |

### 1.3 维修单（Service Record）

| 表 | 关键列 | App 对应 |
|---|---|---|
| `li_service_record` | `sr_number` char(8) PK，详见 §2.2 | 提交、P25 列表、P26 详情 |
| `li_service_record_problem` | `sr_number`+`code` PK、problem/cause/position/location 各 code 列 | 问题行（Problem 页签） |
| `li_service_record_part` | `sr_number`+`code` PK、`part_code`、`qty`、`price`、`human_damage`、`part_return` | 已选零件（Payment Received 页签） |
| `li_service_record_serviceman` | `sr_number` PK、`assign_staff`/`use_staff`/`void_staff`、`status` char(2) | 到場/離場人员（status：NU/UD/VD ✅） |
| `li_service_record_attachment` | `sr_number`+`code` PK、`file_desc`、`file_name`（真实数据形如 `SR239070.pdf` → **文件路径/文件名，非 bytea**） | 相片/扫描件挂接 |
| `li_service_record_onloan_lend` / `_ret` | `sr_number`+`code` PK、`equ_num`、`model_num`、`serial_num`、`item_key_code` | P14/P19 借机流程 |
| `li_service_record_inhouse_col` / `_ret` | 结构同 onloan + `inhouse_num` | 收回/送回客人機器 |
| `li_service_record_se_part_col` / `_use` | 结构同 onloan | Seito Equipment 用件 |

### 1.4 客户与店舖

| 表 | 关键列 | App 对应 |
|---|---|---|
| `li_client` | `code` char(6) PK，详见 §2.3（真实库**无 `name` 列**，仅 `name1`/`name2`） | 店舖名、地址、聯絡、保养信息 |
| `li_client_contact` | `client_code`+`sequence` PK、`name`/`tel`/`mobile`/`email`/`position` | P05 聯絡人/電話 |
| `li_client_hardware` | `client_code`+`item_key_code` PK、`warranty_*`、`provided_by`、`verify` | P07 硬件清单 |
| `li_client_dn` / `li_client_dn_item` | `dn_code` char(8) PK、`client_dn_type` char(2)（取值 SA/SS/SO ✅）；`_item`(dn_code+line、model/serial/qty/item_key_code) | 送貨單號碼校验 |

### 1.5 设备 / 型号 / 零件 / SN

| 表 | 关键列 | App 对应 |
|---|---|---|
| `li_model` | `code` varchar(16) PK、`desc`/`desc1`/`desc2`、`brand_code`、`equipment_type_code`、`ma_labour_only`/`ma_labour_part` | 型号名、保养标签 |
| `li_model_ma` | `model_code`+`model_ma_code` PK、`user_from`/`user_to`、`ma_price` | 保养范围 |
| `li_equipment_type` / `_item` | `code` varchar(16) PK（真实数据形如 `0000000001`）、`type` char(2)（取值 **HW/AS** ✅）、desc 列；`_item` 关联 problem_group | P07 分类名（輕觸電腦/廳面印機… ✅ 与真实 desc 吻合） |
| `li_brand` | `code` varchar(10) PK、`desc1`/`desc2` | 型号副信息 |
| `li_part` | `code` varchar(16) PK、`standard_selling_price`、`stock`/`min_stock`、`small_pic`/`large_pic` binary | P10/P19 零件搜索、报价 |
| `li_part_item` | `part_code`+`model_code` | 零件↔型号兼容 |
| `li_item` | `key_code` char(8) PK、`serial_num`、`model_code`、`status`/`item_type`/`provided_by` char(2)、`client_code`、`document_type`/`document_num` | SN 反查、`SEITO_EQUIPMENT` 判定（取值见 §3.1） |
| `li_item_status_history` | `item_key_code`、`item_status`、`client_code`、`document_*`、`history_date` | SN 状态史 |
| `li_seito_serial` | `serial` char(8) PK、`model_code`、`hardware_serial` | Seito SN 主档 |
| `li_scan_serial` | `code`+`model_code`+`serial_num` PK、`scan_type`（**SI/SO** ✅ Scan In/Out）、`scaned_staff`、`item_key_code` | 扫码记录 |

### 1.6 字典表（下拉源，真实数据已核实 desc1=EN / desc2=TC）

| 表 | 取值实例 ✅ | 对应 |
|---|---|---|
| `li_problem_set` | `PS000001` PDA Problem/PDA 問題 … `PS000016` 集線器/路由器問題（58 组） | P18 Problem Set 下拉 |
| `li_problem_set_item` | `problem_set_code`+`problem_code`（`PB000001` 起）、`level`、`require_detail`、`points`、`problem_type`（取值 **PR/PM/DE**） | P18 Problem 下拉 |
| `li_problem_cause` | `PC000001` 未確定原因(跟進中) … `PC000012` 內部培訓 | P18 Problem Cause 下拉 |
| `li_problem_group` / `_item` | group→set 关联 | 问题组过滤 |
| `li_system_position` | `SP000001` Front-end/前台系統 … `SP000006` 後台系統 | SR System Position 下拉 |
| `li_location` | `LO000001` 主機、`LO000002` 經理電腦、`LO000012` 收銀電腦、`LO000014-22` 廚部/砧板/蒸櫃/打荷… | SR Location 下拉 |
| `li_position` | char(3)，本库为空/用途不明 | ❓（与 SR position char(8) 不对应） |
| `li_reason` | `reason_type` char(2) + `require_remark`：**`SC` 类 = 工单取消原因**（C01 客人要求/C02 沒有零件/C03 多次維修/C04 損壞原因不明/C05 其他(必填原因)/C06 收回借機）；**`WO` 类 = Write-off 原因**（W01-W11） | 取消/作废/核销原因 |
| `li_project_job_type` | 001-012：Add Module/Pre-sale Demo/CDC/Add Equipment/Training/Shop Reinstall/Program Update/Collect Equipment/Site Visit/Standby/Menu Input/SA Jobs | 项目工作类型（**非 job_order.job_type**） |
| `li_bussiness_type` / `li_project_type` | `code` char(2)/char(3) | 业务/项目类型字典 |
| `li_inhouse_status` / `_quot_status` / `_repair_status` | `code` char(2) PK；inhouse_status ~70 码（AN/AO/CA/…/WY，仅英文 desc）、repair_status 12 码（AR/CC/DP/OR/PR/RD/RE/RG/SD/SE/SG/UR）、quot_status 10 码 | 三期 INHOUSE 状态机 |
| `li_client_register_loan_type` | `code` char(5)、`type_desc`、`offline_action` | register/借机类型 |

### 1.7 移动端 / 其他

| 表 | 关键列 | App 对应 |
|---|---|---|
| `li_mobile_device` / `_enroll` / `_config` / `_audit_log` | LI.xml 有定义但**本 dev 库不存在** | ❓ 待确认目标库是否已建（属本项目新增表的可能性大） |
| `li_sign_io` | `io_gate`、`io_type`、`io_datetime`（另有 `li_sign_io_backup`、`li_manual_io`、`li_sms_io`） | ⚠️ 出入闸/拍卡记录，**非签名表**（§4.5） |
| `li_generate_number` | `generate_number`+`generate_type` PK、`mark_void`；本库仅 **MAQ/MAN** 两类（MA 报价/MA 号发号） | 内部单号发号（SR/DN 均为纸单号手工录入） |
| `li_lang_text` | `table_name`+`table_key`+`lang_type`(ENG/TCHIN/SCHIN)+`data` | 报价模块文案，与 App 无关 |

> 📌 **真实库特有表**（LI.xml 未含，265 张中相关者）：`li_repair_record`(+file/part/problem，INHOUSE 维修记录)、`li_in_house_record`(+action/file/in_out/lock/status_history/wait_part)、`li_service_equip_onloan`（借机主档）、`li_stock_*`/`li_part_stock_in|out`/`li_writeoff`（库存）、`li_client_warranty_hour(_hist)`（保养工时账）、`li_part_serviceman`（维修员备件台账）、`li_ma_quotation*`（MA 报价）、`li_equipment_transfer`/`li_onloan_transfer`、`li_supplier(_dn)`、`li_holiday`、`li_remote_method`、`li_broadband_company`。三期 INHOUSE/借机台账可能要用。

---

## 2. 映射明细

### 2.1 Job（App）← `li_job_order` + `li_client`

**`li_job_order` 列分组**（真实库已核实）：

- 标识：`job_number` char(10) PK、`job_type` char(2)、`client_code` char(6)→li_client
- 客户联系：`client_order_no` varchar(50)、`contact` varchar(200)、`tel` varchar(20)、`problem` text
- 执行：`action_type` char(2)、`act_staff` char(7)、`arr_est_time` timestamp、`urgent` boolean、`job_priority` int2、`job_level1-5` double
- 状态：`status` char(1)、`call_time`/`create_time`/`closed_on`、`create_staff`/`last_modify_by`/`closed_by`
- 关联/收费：`follow_job_number`、`not_charge`/`not_charge_staff`、`cancel_void_reason` text
- （LI.xml 新增、真实库暂无：`temp_*` 暂存列、`country`、`contain_sr`、`sr_count`、`client_warranty_type`、服务时段、`remark`）

| App 字段 / Licence 栏位 | 来源 | 状态 |
|---|---|---|
| jobNo | `job_number` char(10)，格式 `YYMM-#####`（如 `2612-00068`） | ✅ |
| 工作類型 | `job_type` char(2) | ✅ 取值已核实，见下表 |
| 工作狀況 | `status` char(1) | ✅ 取值已核实，见下表 |
| 執行類型 | `action_type` char(2) | ✅ 取值已核实，见下表 |
| Job Priority | `job_priority` int2（数据中出现 0-9，UI 标 0-7，默认 0） | ✅ |
| 緊急 | `urgent` boolean | ✅ |
| Job Level 1-5 | `job_level1-5` double | ⏳ 含义 |
| shop.name | `li_client.name1`/`name2`（dev 库已脱敏=Shop Code，中英分工需生产数据确认） | 🔶 |
| shop.address | `li_client.address1-3` + `region` + `country` + `zip`（country 取值：HKG/CBD/IND/AUS/TWN/VNM/CHA/USA/MAY/THA ✅） | ✅ |
| shop.lat/lng | **li_client 无经纬度列**（仅 `mtr_station_1/2`、`light_rail_station`） | ❌ 缺失 → `mobile_client_geo`（§4.1） |
| category 5色 | `urgent` + `job_type` + client `warranty_type` + `arr_est_time` 组合判定 | 🔶 |
| expectedArriveAt 指定到達時間 | `arr_est_time` timestamp | ✅ |
| assignee 執行員工 | `act_staff` char(7) → `mn_staff.code` | ✅ |
| 客戶落單號 | `client_order_no` varchar(50) | ✅ |
| Follow Job | `follow_job_number` char(10) 自关联 | ✅ |
| Not Charge | `not_charge` + `not_charge_staff` | ✅ |
| problem 描述 | `problem` text | ✅ |
| callTime 落單時間 | `call_time` / `create_time` | ✅ |
| 取消/作廢原因 | `cancel_void_reason` text；`li_reason` 有 `SC` 类取消原因码（C01-C06，C05 必填备注）——存码还是存文本 ❓ | 🔶 |
| myStatus（App 流程态） | 不落 li_*，由 mobile 事件流重建 | ✅ 走 mobile_* |

**`job_type` char(2) — 真实数据 10 个 code，对齐 UI 11 项**（35 万行）：

| code | 行数 | UI 标签 |
|---|---|---|
| SC | 320,275 | 維修要求（Service Call） |
| DY | 16,915 | Delivery（样本确认：送貨/送回維修機/收回借機） |
| PM | 12,429 | SC Check & PM（样本：Software PM Check） |
| IN | 1,257 | 內部 |
| FM | 377 | Forum |
| RE | 276 | Re-engineering |
| RQ | 201 | Request |
| TS | 67 | Troubleshoot |
| PJ | 32 | 工程工作（样本：「PJ job：安裝全場新機」「Project job」） |
| TR | 10 | Training |
| — | — | PMD Job（数据中未出现，可能弃用或与 PJ 同码 ❓） |

**`status` char(1) — 3 个 code**：

| code | 行数 | UI 标签 |
|---|---|---|
| C | 351,367 | 結束 |
| O | 444 | 開放 |
| F | 28 | Following |
| — | — | 定排工作：数据中无独立码；🔶 推断 = `O` + `act_staff` 已指派派生（本库 O 行中 128 行已指派、316 行未指派，支持此推断） |

**`action_type` char(2) — 8 个 code 对齐 UI 7 项**：

| code | 行数 | UI 标签 |
|---|---|---|
| RM | 170,236 | 遙控支援（Remote） |
| ON | 145,199 | 現場支援（On-site） |
| CL | 28,131 | 取消（Cancel） |
| VD | 6,463 | 作廢（Void） |
| PH | 1,284 | 電話支援（Phone） |
| IH | 506 | In House |
| TR | 8 | Training |
| ` `/NULL | 12 | 未填 |

### 2.2 ServiceRecord ← `li_service_record` + 子表

**`li_service_record` 列分组**（真实库已核实；无 `temp_approval*`/`country`）：

- 标识：`sr_number` char(8) PK、`job_number` char(10)、`client_code`
- 人员：`create_staff`/`handle_staff`/`job_create_staff` char(7)
- 时间：`arr_datetime`/`dept_datetime`（**到場/離場**）、`create_datetime`/`job_create_datetime`
- 收费：`pay_received`、`part_total`、`charge_hours`/`free_hours` int2、`charge_amt`、`charge_type` char(2)、`dn_num`/`dn_amt`
- 审批：`approval` char(2)+`approval_by`/`approval_datetime`、`reset_charge_*`
- 积分：`travelling/input/problem/working/delivery/pm_incentive_point`、`incentive_verify_*`
- 其他：`pi_number`、`auto_sign_out`、`remark`/`follow_up`/`late_input_reason` text

> ⚠️ **SR 号结论**（SOP STEP 14 + 真实数据佐证）：SR 号码 = **纸本 SR 单预印编号**手工录入，不走系统发号。真实前缀分布：`RM` 178,912 / `SR` 154,190 / `IH` 1,158 / `PH` 603 / `MG` 343 / `SG` 300 / `BJ` 96 等——**RM/SR 都在 li_service_record**，还有 IH(Inhouse?)/PH 等其他纸本前缀。App 录入须允许自由格式 char(8)，勿假设 `SR` 前缀。
> `li_generate_number` 本库仅 MAQ/MAN 两类（MA 报价/MA 号）——不用于 SR/DN。

Licence SR 页签 ↔ 列对照：

| Licence 页签 → 栏位 | 来源 | 状态 |
|---|---|---|
| （头）SR Number | `sr_number` char(8)，手工录入纸本预印号（前缀自由：SR/RM/IH/…） | ✅ |
| （头）Job Number | `job_number` char(10) | ✅ |
| （头）到場/離場日期時間 | `arr_datetime` / `dept_datetime` | ✅ |
| Payment Received → DN Number/Amount | `dn_num` / `dn_amt` | ✅ |
| Payment Received → Service Charge | `charge_amt` + `charge_type` char(2) | ✅ |
| Payment Received → 已收 | `pay_received` | ✅ |
| 特別費用类别 | `charge_type`，真实取值 **HR/CC/RC**：`HR` = 時間收費（remark 实例「PERCALL ONSITE首1.5小時收費HKD$1600」「非保養維修兩小時 $1100」→ 对应**非保養時間費用**）；CC/RC 样本金额均为 0，对应（非保養客戶費用/運輸費/借機費/其他）中的哪两项 ❓ | 部分 ✅，CC/RC ❓ §4.3 |
| Payment Received → Parts | `li_service_record_part`：`part_code`、`qty`、`price`（Unit Price 自动带出）、`human_damage`、`part_return` | ✅ |
| Problem → Equipment/Collected Item | `problem.equipment_num` / `item_key_code`→li_item | ✅ |
| Problem → Serial/Model | `problem.serial_num` / `model_num` | ✅ |
| Problem → Problem Set | `problem.problem_set` → `li_problem_set.code`（PS 前缀） | ✅ |
| Problem → Problem | `problem.problem_item` → `li_problem_set_item.problem_code`（PB 前缀） | ✅ |
| Problem → Problem Cause | `problem.problem_cause` → `li_problem_cause.code`（PC 前缀） | ✅ |
| Problem → System Position | `problem.position` char(8) → `li_system_position.code`（SP 前缀） | ✅ |
| Problem → Location | `problem.location` char(8) + `location_additional` → `li_location.code`（LO 前缀） | ✅ |
| Problem → Solution | `problem.remark` text（无独立列） | 🔶 |
| Problem → Incentive Points | `default/adjust_incentive_point`、`incentive_type`、`count_incentive` | ✅ |
| Problem → Use Printer Box | `problem.printer_box` boolean | ✅ |
| Problem → Delivery Part | `problem.delivery_part_code` varchar(16) | ✅ |
| In House / On-Loan | `_inhouse_col`/`_inhouse_ret`（`inhouse_num`）、`_onloan_lend`/`_onloan_ret`（`equ_num`、`sr_problem_code`→问题行） | ✅ |
| Files | `li_service_record_attachment`，`file_name` 形如 `SR239070.pdf` → **文件系统/对象存储引用，非 bytea** | ✅ |
| Travel Fare（交通工具/From-To/Fare/Remark） | **无对应表/列**——候选：`charge_amt`+`charge_type` 或 `remark`/`follow_up` | ❓ §4.3 |
| More → Remark/Follow Job/Late Input/PI | `remark`/`follow_up`/`late_input_reason` text、`pi_number` | ✅ |
| 审批 | `approval` char(2)，取值 **NO/PA/NC/PC**（NO=无审批人 30.5 万行；PA=已审批 1.9 万行有 approval_by；NC/PC 语义 ❓） | 部分 ✅ |
| 签名 | `li_sign_io` 是出入闸表**非签名**；大概率走 attachment（SR 扫描 PDF 已是此模式）或需新表 | ❓ §4.5 |
| 维修员关联 | `li_service_record_serviceman.status`：取值 **NU/UD/VD**（🔶 NU=新增指派/UD=已执行/VD=作废） | 🔶 |

### 2.3 客户 / 设备 / 零件 / SN / 字典

**`li_client` 列分组**（真实库已核实）：

- 标识：`code` char(6) PK、`office_code`、`type` char(1)（**S/C**）、`status` char(1)（**N/C/U**）、`stop_service`、`country` char(3)（HKG/CBD/…）、`region` char(3)
- 名称：`name1`/`name2`/`bill_name`/`ma_name`（**无 `name` 列**；dev 库 name1/name2 已脱敏为 Shop Code）
- 联系：`tel`/`fax`/`email`、`address1-3`、`zip`
- 保养：`warranty_type` char(2)（取值 **PC/SH/NS/NA/BW/SS/NH**——🔶 推测 SH=Software & Hardware、NH=No Hardware、NS=No Software、NA=None、PC=Per Call?）、`warranty_start/end_date`、`warranty_contract_hour`/`warranty_hour_bal`、`warranty_remark`、`last_warranty_type`
- 服务量：`on_site_job_count(_bal)`、`remote_job_count(_bal)`、`job_count_service`
- 时段：`normal|holiday_service_start|end` time
- 位置：`mtr_station_1/2`、`light_rail_station`（**无 lat/lng**）
- 商务：`payment_terms` char(1)（取值 **B/C/A**——🔶 B=Billing/C=COD/A=Account?）、`credit_limit`/`credit_day`、`bussiness_type` char(2)
- 人员：`handled_by`/`salesman`/`projectman`
- 其他：`licence_code`、`hasp_*`、`remote_method*`、`allow_register`/`allow_connect`、`chain_code`

**`li_client_hardware`**：`client_code`+`item_key_code` PK、`delivery_date`/`start_use_date`、`warranty_*`/`current_warranty_*`、`provided_by`、`verify`、`location`

| 对象 | 关键映射 | 状态 |
|---|---|---|
| 型号 | `li_model.code` PK、`desc`/`desc1`/`desc2`、`brand_code`、`equipment_type_code`、`require_serial`、`warranty_month`、`ma_labour_only`/`ma_labour_part`（人工及零件/只包人工价）、`ma_gift` | ✅ |
| MA 范围 | `li_model_ma`：`model_code`+`model_ma_code`、`user_from`/`user_to`、`ma_price` | ✅ |
| 设备分类 | `li_equipment_type.code` PK、`type`（HW/AS ✅）、desc 列（真实数据：輕觸式電腦/針式打印機/後備電池/付款終端機/掃瞄器…） | ✅ |
| 零件 | `li_part.code` PK、`standard_selling_price`（售價=报价）、`stock`/`min_stock`、`small_pic`/`large_pic` binary；`li_part_item` 限定适用型号 | ✅ |
| SN 设备 | `li_item.key_code` PK、`serial_num`、`model_code`、`status`/`last_status`/`item_type`/`provided_by`、`client_code`、`document_type`/`document_num`、`master_serial_num`；史 `li_item_status_history` | ✅ 取值见 §3.1 |
| Seito SN | `li_seito_serial.serial` PK、`model_code`、`hardware_serial`；`li_scan_serial`（SI/SO） | ✅ |
| 送货单 | `li_client_dn.dn_code` PK、`client_dn_type`（SA/SS/SO ✅）、`delivered_comfirm_*`/`chop_confirmed_*`；`_item` | ✅ |
| 发号 | `li_generate_number` 仅 MAQ/MAN 两类在用 | ✅ |
| 员工 | `mn_staff.code` PK、`name1`/`name2`、`email`、`dept`/`post`、`outlet` | ✅ |

**`li_item` 取值（真实数据）**：

| 列 | 取值（按行数） | 🔶 推断含义 |
|---|---|---|
| `status` | IU / WO / DE / IN / UD / IH / OL / IP | IU=In Use、OL=**On-Loan 借出**（培训纪要证实）、WO=Write-off/仓存?、DE=Delivered?、IN=Inhouse、IP=In Progress、UD=Used |
| `provided_by` | SE / CL / GU | SE=Seito 提供、CL=Client 提供、GU=? |
| `item_type` | SA / SE / ST / OE / GU | SE=Seito Equipment?（**`SEITO_EQUIPMENT` 判定候选：provided_by='SE' 或 item_type='SE'** ❓） |
| `document_type` | SR / WO / SO / SN / ST | SR=Service Record、WO=Write-off、SO=Stock Out |

### 2.4 mobile_* / App 自有数据

- `li_mobile_*` 表在 LI.xml 中有定义但**本 dev 库不存在**——需确认目标 Licence 库是否已部署这些表；否则仍按新增 `mobile_*` 自建：`mobile_session`、`sync_operation`、`qr_token`、`photo_blob`、`mobile_client_geo`（补经纬度，§4.1）。

---

## 3. 已确认的取值约定（真实数据）

- `desc1` = 英文、`desc2` = 繁中 ✅（li_problem_set/cause/system_position/location/reason/equipment_type 全部如此；`li_inhouse_*_status` 两列均为英文）
- SR/RM 号 = 纸本预印号手工录入（前缀自由，非发号）✅
- `li_generate_number` 仅 MAQ/MAN（MA 报价/MA 号）✅
- `li_scan_serial.scan_type` = SI/SO ✅；`li_client_dn.client_dn_type` = SA/SS/SO ✅
- `li_service_record_attachment.file_name` = 文件名引用（`SR239070.pdf`）✅

## 4. 待确认清单

### 4.1 结构性

| # | 事项 | 说明 |
|---|---|---|
| 1 | geofence | `li_client` 确认无经纬度 → (a) 新表 `mobile_client_geo`（推荐）；(b) geocode 缓存 |
| 2 | Schema 漂移 | LI.xml（新版）vs 真实库（旧版）列差异已列 §2.1；mobile-api 以哪个版本为目标？生产库 schema 版本？ |
| 3 | `li_mobile_*` 表 | 目标库是否已部署？ |

### 4.2 枚举残余

| # | 事项 | 说明 |
|---|---|---|
| 1 | PMD Job 的 job_type code | 数据中未见（仅 10 码对 11 标签） |
| 2 | 定排工作 | 是否= `O`+已指派 派生？需 Licence 团队确认 |
| 3 | `cancel_void_reason` | 存 `li_reason` SC 类 code 还是自由文本 |
| 4 | `charge_type` CC/RC | 对应哪两项费用类别；五类费用是否还有其它 code |
| 5 | `approval` NC/PC、`serviceman` NU/UD/VD、`li_item` status 全含义、`provided_by` GU、`warranty_type` 7 码、`payment_terms` B/C/A、`li_client.type` S/C、`status` N/C/U | 推断已注 §2，需官方确认 |
| 6 | `name1`/`name2` 中英分工 | dev 库已脱敏，需生产数据 |
| 7 | `SEITO_EQUIPMENT` 判定 | `provided_by='SE'` vs `item_type='SE'` |

### 4.3 业务

| # | 事项 | 说明 |
|---|---|---|
| 1 | Travel Fare 落点 | LI.xml/真实库均未见专表，是否并入 charge_amt+charge_type（運輸費） |
| 2 | 签名图 | 旧系统存哪（`li_sign_io` 非签名）；建议走 attachment file 模式 |
| 3 | `job_level1-5`、`li_position`、`li_project_job_type` 在 Job Order 语境的用途 | — |
