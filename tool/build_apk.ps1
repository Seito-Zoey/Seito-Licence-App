# APK 打包命名约定：licenceApp_<versionName>_<yyyyMMdd>_<HHmm>.apk
#   licenceApp_  固定前缀
#   versionName  取 pubspec.yaml 的 version（1.0.0b+3 → 1.0.0b；beta 后缀在 pubspec 里写）
#   时间戳       构建时刻，精确到分
# 全部参数原样透传给 flutter build apk --release，例如：
#   tool\build_apk.ps1 --dart-define=API_BASE_URL=http://192.168.6.106:3000/api `
#                      --dart-define=AMAP_ANDROID_KEY=xxxxxxxx
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$FlutterArgs
)

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)

$version = (Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*([^\s+]+)').Matches.Groups[1].Value
if (-not $version) { throw 'pubspec.yaml 缺少 version 字段' }
$timestamp = Get-Date -Format 'yyyyMMdd_HHmm'
$apkName = "licenceApp_${version}_$timestamp.apk"

flutter build apk --release @FlutterArgs
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$outDir = 'build/app/outputs/flutter-apk'
$built = Join-Path $outDir 'app-release.apk'
if (-not (Test-Path $built)) { throw "未找到构建产物 $built" }
Copy-Item $built (Join-Path $outDir $apkName) -Force
Write-Host "APK: $outDir/$apkName"
