# AGENTS.md

seito_licence_app（现场维修服务管理 App，Flutter）。开发规范见
`.devin/skills/flutter-dev-standards/`（入口 SKILL.md，按主题拆分册），写代码前先读。

## ⚠️ 批量改文件的编码坑（2026-12 事故）

**不要用 PowerShell `Get-Content` / `Set-Content` 批量读写本仓库的 Dart 文件。**
它们按系统 ANSI（GBK）解码/编码，会把 UTF-8 中文打成 `?` 且吞换行
（曾一次损坏 17 个文件 ~276 处）。git diff / git cat-file 经 cmd 管道输出时
显示的 `�` 是控制台转码假象，判断真实编码要按字节看（`EF xx xx` = UTF-8 中文）。

批量改名的安全做法：

```powershell
# 读/写都显式 UTF-8（无 BOM）
$t = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
[System.IO.File]::WriteAllText($path, $t2, (New-Object System.Text.UTF8Encoding($false)))
```

或直接用 `dart` / `perl` 脚本处理。改完必扫 `[regex]::Matches($t,'\uFFFD')` 验证。

## 环境

- Flutter SDK：`D:\software\flutter\bin\flutter.bat`（不在 PATH）
- `rg`/`python` 不在 PATH；`dart`、`node` 可用
- 真机：iMin NTF211NLA448F0071（无 GMS，定位走高德 SDK 网络定位，非系统 GPS）
- `flutter test` 在本机因 native-assets 工具链跑不了；验证靠 `dart analyze`

## 常用命令

```bash
D:\software\flutter\bin\dart.bat analyze lib test   # 静态检查（须零告警）
D:\software\flutter\bin\flutter.bat build apk --debug \
  --dart-define=API_BASE_URL=http://192.168.6.106:3000/api
# 产物：build\app\outputs\flutter-apk\app-debug.apk
# l10n 改了 arb 后：flutter gen-l10n（或 build 时自动生成）
```

## 后端

- 服务端仓库：`D:\work\SeitoLicence\seito-licence-sever`（NestJS，见其 AGENTS.md）
- App 面向的 API 契约：`docs/api/app-api-guide 7.md`（最新）
