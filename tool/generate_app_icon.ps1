# launcher 图标：品牌蓝 #4781C3 底 + "Seito Licence" 白字（Segoe UI Bold）。
# Android: mipmap-* 静态圆角 PNG（旧机型）+ mipmap-anydpi-v26 adaptive icon
#   (背景纯蓝 + 前景透明底白字, 文字控制在 66% 安全区内)；
# iOS: 直角满幅 PNG（系统自带圆角蒙版）。
# 用法: powershell -ExecutionPolicy Bypass -File tool/generate_app_icon.ps1
Add-Type -AssemblyName System.Drawing

$size = 1024
$bg = [Drawing.Color]::FromArgb(0x0F, 0x35, 0x57)

function New-Icon([int]$s, [bool]$rounded) {
  $bmp = New-Object Drawing.Bitmap($s, $s)
  $g = [Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.TextRenderingHint = 'AntiAlias'
  $g.Clear([Drawing.Color]::Transparent)
  if ($rounded) {
    $r = [int]($s * 0.18); $d = $r * 2
    $path = New-Object Drawing.Drawing2D.GraphicsPath
    $path.AddArc(0, 0, $d, $d, 180, 90)
    $path.AddArc($s - $d, 0, $d, $d, 270, 90)
    $path.AddArc($s - $d, $s - $d, $d, $d, 0, 90)
    $path.AddArc(0, $s - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    $g.FillPath((New-Object Drawing.SolidBrush($bg)), $path)
    $path.Dispose()
  } else {
    $g.Clear($bg)
  }
  Draw-Text $g $s 0.78
  $g.Dispose()
  return ,$bmp
}

# adaptive icon 前景层: 108dp 画布, 中央 72dp 安全区 -> 文字限制在 56% 宽,
# 安全区边缘之外再留 ~5px 余量, 圆形裁切不碰字
function New-Foreground([int]$s) {
  $bmp = New-Object Drawing.Bitmap($s, $s)
  $g = [Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.TextRenderingHint = 'AntiAlias'
  $g.Clear([Drawing.Color]::Transparent)
  Draw-Text $g $s 0.56
  $g.Dispose()
  return ,$bmp
}

# 以最长行 "Licence" 实测宽度反推字号, 保证文字总宽 <= s * maxWidthRatio,
# 即左右各留 (1-maxWidthRatio)/2 的空白, 任何尺寸下都不顶边
function Draw-Text([Drawing.Graphics]$g, [int]$s, [float]$maxWidthRatio) {
  $fmt = New-Object Drawing.StringFormat
  $fmt.Alignment = 'Center'
  $fmt.LineAlignment = 'Center'
  $trialEm = [float]($s * 0.10)
  $font = New-Object Drawing.Font('Segoe UI', $trialEm, [Drawing.FontStyle]::Bold)
  $measured = ($g.MeasureString('Licence', $font)).Width
  $font.Dispose()
  $em = [float]($trialEm * ($s * $maxWidthRatio) / $measured)
  $font = New-Object Drawing.Font('Segoe UI', $em, [Drawing.FontStyle]::Bold)
  $rect = New-Object Drawing.RectangleF(0, 0, $s, $s)
  $g.DrawString("Seito`nLicence", $font, [Drawing.Brushes]::White, $rect, $fmt)
  $font.Dispose(); $fmt.Dispose()
}

function Save-Scaled([Drawing.Bitmap]$src, [string]$path, [int]$w) {
  $small = New-Object Drawing.Bitmap($w, $w)
  $sg = [Drawing.Graphics]::FromImage($small)
  $sg.InterpolationMode = 'HighQualityBicubic'
  $sg.SmoothingMode = 'AntiAlias'
  $sg.DrawImage($src, 0, 0, $w, $w)
  $sg.Dispose()
  $small.Save($path, [Drawing.Imaging.ImageFormat]::Png)
  $small.Dispose()
}

$icon = New-Icon $size $true
$icon.Save("assets/icon/seito_licence_icon.png", [Drawing.Imaging.ImageFormat]::Png)

$res = 'android/app/src/main/res'
@{ 'mipmap-mdpi' = 48; 'mipmap-hdpi' = 72; 'mipmap-xhdpi' = 96;
   'mipmap-xxhdpi' = 144; 'mipmap-xxxhdpi' = 192 }.GetEnumerator() |
  ForEach-Object { Save-Scaled $icon "$res/$($_.Key)/ic_launcher.png" $_.Value }
$icon.Dispose()

# adaptive icon 前景层 (108dp: mdpi=108 ... xxxhdpi=432)
$fg = New-Foreground 432
@{ 'mipmap-mdpi' = 108; 'mipmap-hdpi' = 162; 'mipmap-xhdpi' = 216;
   'mipmap-xxhdpi' = 324; 'mipmap-xxxhdpi' = 432 }.GetEnumerator() |
  ForEach-Object { Save-Scaled $fg "$res/$($_.Key)/ic_launcher_foreground.png" $_.Value }
$fg.Dispose()

$ios = New-Icon $size $false
$dir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
@{
  'Icon-App-1024x1024@1x.png' = 1024; 'Icon-App-20x20@1x.png' = 20
  'Icon-App-20x20@2x.png' = 40; 'Icon-App-20x20@3x.png' = 60
  'Icon-App-29x29@1x.png' = 29; 'Icon-App-29x29@2x.png' = 58
  'Icon-App-29x29@3x.png' = 87; 'Icon-App-40x40@1x.png' = 40
  'Icon-App-40x40@2x.png' = 80; 'Icon-App-40x40@3x.png' = 120
  'Icon-App-60x60@2x.png' = 120; 'Icon-App-60x60@3x.png' = 180
  'Icon-App-76x76@1x.png' = 76; 'Icon-App-76x76@2x.png' = 152
  'Icon-App-83.5x83.5@2x.png' = 167
}.GetEnumerator() |
  ForEach-Object { Save-Scaled $ios "$dir/$($_.Key)" $_.Value }
$ios.Dispose()

Write-Host "icon generated: bg=#0F3557, 'Seito Licence' white text"
Write-Host "  android: mipmap x5 + adaptive foreground x5"
Write-Host "  ios: AppIcon.appiconset x15"
