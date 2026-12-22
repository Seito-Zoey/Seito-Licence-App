# 代码审查报告

- **日期**: 2026-12-22 12:42（处理后更新）
- **审查者**: Devin (AI)
- **结论**: 通过（严重项已修复；两项建议按用户决定不入本次提交）
- **风险等级**: 低

## 变更文件

```
.devin/skills/flutter-dev-standards/layout.md      |  27 +
.gitignore                                         |   2 +
android/app/src/main/AndroidManifest.xml           |   1 +
android/gradle.properties                          |   2 +
docs/01-architecture.md                            |   2 +-
docs/04-db-field-mapping.md                        | 383 +++++++++---
docs/app-api-guide-new.md                          | 462 ------------
docs/feature/repair.md                             |   2 +-
docs/local-dev-setup.md                            | 112 ----
lib/app/router.dart                                |   8 +-
lib/features/arrival/views/arrival_view.dart       |  49 +-
lib/features/auth/views/otp_login_form.dart        |  69 +--
lib/features/repair/bloc/repair_draft_bloc.dart    |   7 +
lib/features/repair/views/add_hardware_page.dart   | 164 ++++-
lib/features/repair/views/hardware_work_page.dart  |  71 +-
lib/features/repair/views/repair_page.dart         |  20 +-
lib/features/repair/widgets/draft_hardware_card.dart|   2 +-
lib/features/shop/bloc/parts_search_bloc.dart      |  21 +-
lib/features/shop/data/repositories/api_shop_repository.dart |   8 +-
lib/features/shop/domain/repositories/shop_repository.dart  |   3 +-
lib/features/shop/views/parts_search_page.dart     |  54 +-
lib/features/shop/views/shop_page.dart             |  57 +-
lib/features/shop/views/shop_records_page.dart     |  30 +-
lib/features/shop/views/sn_search_page.dart        | 664 ++++++++++++++++----
lib/features/shop/widgets/hardware_context_line.dart |  39 ++
lib/features/shop/widgets/repair_record_list.dart  |  44 ++
lib/l10n/*.arb (×4) + generated/*.dart              | ~380 行
lib/shared/barcode/barcode_photo_analyzer.dart     | 244 +++++++（新，已合并单次解码+dispose）
lib/shared/widgets/underline_text_field.dart       | 107 +++（新）
pubspec.yaml / pubspec.lock                        | mobile_scanner → flutter_zxing 4.1.0 + mlkit_text
test/（3 个文件新增/更新）                          | ~180 行
```

## 变更概述

本次变更两大主线：

1. **扫码栈迁移**：`mobile_scanner` → `flutter_zxing`（zxing-cpp）+ `google_mlkit_text_recognition`。新增 `BarcodePhotoAnalyzer`（整图→OCR 读 SN 明文→内存切块→放大切块四段识别链）；P08 SN 搜索页重写为按需相机 + 扫描线动画取景框 + 拍照识别兜底（中央错误卡+重试）；live/拍照命中均自动查询。
2. **PRD §4.1 对齐**：P07 硬件卡片点击 → 底部面板「維修記錄/合用零件」；P08/P10 支持 `ShopHardware` extra 进入「查看模式」（隐藏扫码/搜索 UI，页首显示名称+型号+SN）；`searchParts` 增加 `modelCode` 走服务端 `/models/{code}/parts` 合用零件端点；抽取 `RepairRecordList`、`HardwareContextLine`、`UnderlineTextField` 三个共用组件。

另有：到场页「我已到場/進入店舖」主次操作互换 + 取消到場二次确认；P13 新增硬件 SN 去重（大小写不敏感，UI+bloc 双层）；照片缩图加 × 删除徽标（长按保留）；维修总览页间距紧凑化；`kotlin.incremental=false` 修跨盘增量编译崩溃；`enableOnBackInvokedCallback` 适配 Android 预测返回。

## 审查详情

### 🚨 严重问题（必须修复）

| # | 文件 | 位置 | 问题描述 | 建议修复方式 |
|---|------|------|----------|-------------|
| 1 | `add_hardware_page.dart` | `_pickAndScan`/`_lookup` L60-101 | `_lookup()` 内 `repo.fetchShopHardware()` **未捕获异常**：网络异常时异常向上穿透，`_recognizing` 永远停在 `true` → 「拍照/相册」两个按钮**永久置灰**且无任何错误提示，页面功能瘫痪 | `_recognizing = false` 放进 `try/finally`，或 `_lookup` 内 try/catch 吞掉（反查失败本就不应阻塞录入）；同时 `setState` 前已有 `mounted` 检查，逻辑不变 |

**处理结果**：✅ 已修复——`_recognizing` 复位移入 `try/finally`；`_lookup` 自带 try/catch + `repair.sn_lookup_error` 日志，反查失败静默不阻塞录入。

### ⚠️ 建议修改（强烈建议）

| # | 文件 | 位置 | 问题描述 | 建议修复方式 |
|---|------|------|----------|-------------|
| 1 | `api_config.dart` | L6-9 | 默认 `baseUrl` 改为个人局域网 IP `192.168.6.103` 并将旧值注释保留——环境特异配置入库会覆盖所有开发机的默认值，他人 clone 即连不上；注释掉的死代码也属噪音 | 恢复公共默认值（或改 localhost），个人环境用 `--dart-define=API_BASE_URL=` 覆盖，勿提交 |
| 2 | `barcode_photo_analyzer.dart.mlkit.bak` | 全文件 | 351 行含 `mobile_scanner` 引用的**过时备份入库**——git 历史已是备份，入库文件随主代码腐烂且污染全文检索 | `git rm --cached` 撤出仓库（本地自行保留） |

**处理结果**：
- #1 `api_config.dart`：🔵 已按要求**不入本次提交**——改动留在工作区未暂存（` M`），个人 IP 仅本地生效；长期仍建议改用 `--dart-define=API_BASE_URL=`。
- #2 `.mlkit.bak`：🔵 已按要求**不入本次提交**——文件保持未跟踪（`??`），本地保留。

### 💡 优化建议（可选改进）

| # | 文件 | 位置 | 建议内容 |
|---|------|------|----------|
| 1 | `barcode_photo_analyzer.dart` | `_decodeRgba`/step4 | 同一文件 `instantiateImageCodec` **解码两次**（step3 的 RGBA 和 step4 的 `ui.Image`）；且两处 `ui.Image` 均未 `dispose`——12MP 原图每帧约 48MB 原生内存。建议复用同一次解码、用完 `dispose()` |
| 2 | `hardware_work_page.dart` | `_PhotoThumb` × 徽标 | 删除徽标 18×18 < 44dp 最小触控指引——包一层 `Padding`/`GestureDetector(behavior: opaque)` 扩到 ≥32 触控区（视觉尺寸不变） |
| 3 | `app_zh_TW.arb` 等 | `shopPartsModelFilter` | 改用 `HardwareContextLine` 后该键已无调用方——死键，可删（或留着备用，二选一统一即可） |
| 4 | `arrival_view.dart` | `_cancelArrival` | `actionsPadding: EdgeInsets.zero` 意图不明显——若为 `ConfirmDialogActions` 全宽布局所需，补一行注释说明 |
| 5 | `sn_search_page.dart` | `scannerH` 计算 | 硬件记录模式（hardware 非空）下 `scannerH`/`math` 仍被计算——无害，可在 LayoutBuilder 内加 early-return 分支减少无谓计算（可读性优先） |

**处理结果**：
- #1 双重解码：✅ 已修复——`_decodeImage` 单次解码，`ui.Image` 同时喂 step3 内存切块（`toByteData`）与 step4 放大切块；`image.dispose()` + `codec.dispose()` 入 `finally`，`_decodeRgba` 已删（12MP 场景省一次 ~48MB 原生解码）。
- #2 徽标触控区：✅ 已修复——`Padding(7)` + `HitTestBehavior.opaque`，触控区 18→32px，视觉不变（贴边 2px 约束下取 32 为上限，误触由二次确认弹窗兜底）。
- #3 `shopPartsModelFilter` 死键：🔵 保留——以后做「型号内筛选」可复用。
- #4 `actionsPadding: zero`：🔵 核实无需改——`ConfirmDialogActions` 文档注释已声明该契约（「须配合 `actionsPadding: EdgeInsets.zero` 使用，才能贴齐弹窗底边」），且全仓 10 个调用点口径一致，单点注释反而制造噪音。
- #5 `scannerH`：🔵 保留——纯算术无分配，early-return 收益不足抵可读性损失。

## 已验证项

- `flutter analyze` **零告警**（处理后复检）
- import 路径与 git 文件名大小写检查：**0 处不一致、0 缺失**
- 新增测试：bloc 层 modelCode 透传、repo 层 `/models/{code}/parts` 端点、SN 去重（含大小写）、P08 布局冒烟测试——mocktail named-arg stub 写法正确
- `flutter_zxing: 4.1.0` 精确版本锁定（供应链安全口径）
- 相机权限 manifest 已声明；`ScannerException` 诊断日志已埋点（`shop.sn_camera_error`/`sn_scanner_state`）
- ⚠️ 本机 `flutter test` 仍不可跑（zxing 宿主编译需 VS BuildTools）——测试用例未经执行验证，建议 CI 跑一遍

## 总结

主体质量高：状态机闭环完整（占位→相机→命中→错误卡重试）、组件抽取合理、测试与文档同步。审查发现的 1 个严重项（`_recognizing` 卡死）与 2 个优化项（双重解码、徽标触控区）均已修复并复检通过；个人 IP 默认值与 `.bak` 备份按用户决定不进入本次提交；其余优化项核实后保留现状。**可提交。**

遗留：本机 `flutter test` 不可跑（zxing 宿主编译需 VS BuildTools），新增测试待 CI 验证；`assets/images/` 目录未跟踪（`??`），若为功能资源需另行 `git add`。
