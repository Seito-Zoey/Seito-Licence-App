# 设计体系：调色板与主题

> 《Flutter 开发规范》分册 · 返回索引：[SKILL.md](SKILL.md)
>
> 本册回答：颜色放哪、怎么命名、组件怎么取色、亮暗主题怎么建。

## 4.14 三层颜色体系

```
AppPalette          ← lib/shared/theme/app_palette.dart
                      全项目唯一允许写 Color(0x...) / Colors.* 的地方
      ↓ 引用
AppThemeColors      ← 语义层：role → AppPalette.*，自己不许造色
      ↓ 引用
context.appColors   ← 组件：只用语义 token，不碰色值
```

四条硬规则：

1. **只有 `app_palette.dart` 可以出现 `Color(0x...)` / `Colors.*`。**
2. `AppThemeColors` 只引用 palette，不自己写色值。
3. 组件只用 `context.appColors.xxx`，**不 import palette**。
4. 有测试守着：`test/theme/color_discipline_test.dart`。

## 4.15 调色板：命名 = 色相 + 明度

| 色相 | 档位 | 用途 |
|---|---|---|
| `blue` 50–900 | 品牌主色 | primary / hover / pressed / disabled |
| `green` 50–700 | 成功 | success |
| `orange` 50–700 | 警告 | warning |
| `red` 50–700 | 危险 | danger |
| `gray` 50–900 | 中性 | 文字、边框、背景 |

- 50 最浅、900 最深；新增颜色取最接近的档位，不要为了插一个色重排全部编号。
- 白色 / 黑色 / 透明 / 遮罩单独命名（`white` / `black` / `transparent` / `overlayLight`）。
- 参考 Element UI 的语义色：primary `#409EFF`、success `#67C23A`、warning `#E6A23C`、
  danger `#F56C6C`、info `#909399`；文字 `#303133 / #606266 / #909399 / #C0C4CC`；
  边框 `#DCDFE6 / #E4E7ED`；背景 `#F5F7FA`。

## 4.16 语义色：字段名用角色，不带颜色词

`AppThemeColors` 的字段（亮暗两套都必须给值）：

| 分组 | 字段 |
|---|---|
| 品牌 | `primary` · `primaryHover` · `primaryPressed` · `primaryDisabled` |
| 状态 | `success` · `warning` · `danger` · `info` |
| 文字 | `textPrimary` · `textRegular` · `textSecondary` · `textPlaceholder` · `textInverse` |
| 表面 | `background` · `surface` · `surfaceMuted` |
| 描边 | `border` · `divider` |
| 禁用 | `disabledBackground` · `disabledText` |
| 遮罩 | `overlay` |

口径：

- 正文 → `textPrimary`；次要正文 → `textRegular`；辅助说明 → `textSecondary`；占位 → `textPlaceholder`。
- 页面底 → `background`；卡片 / 弹层 / 输入框底 → `surface`；浅填充 → `surfaceMuted`。
- 分割线 → `divider`；控件描边 → `border`。
- 品牌色上的文字 → `textInverse`。

**深色角色口径（M3 对齐，`test/theme/dark_contrast_test.dart` 有护栏）：**

- `border` = **交互描边**（M3 `outline`）：输入框/下划线/签署板/可点容器，dark ≥3:1。
- `divider` = **装饰发丝线**（M3 `outlineVariant`）：卡片边、分隔线、顶部分割线，dark 可见但低调（~2:1）。
- 文字保证 ≥4:5:1：`textSecondary`=onSurfaceVariant 档、`textPlaceholder` 也是可读文字不是装饰。
- 深色小字光晕补偿：dark `TextTheme` ≤titleMedium 字重 w400→w500（`app_theme.dart _darkTextTheme`），大标题不动。

## 4.17 主题构建

- `AppThemeColors` 是 `ThemeExtension<AppThemeColors>`，支持亮暗切换与 `lerp` 过渡。
- `AppTheme.light()` / `AppTheme.dark()` 把语义色映射到 `ColorScheme` + 各组件主题
  （AppBar、Card、Input、FilledButton、TextButton、SnackBar、Dialog、Divider、Icon）。
- `MaterialApp(theme:, darkTheme:, themeMode: ThemeMode.system)`。

**新增一个主题字段的固定动作，一个都不能漏：**

```
构造函数参数 → 字段 → light 值 → dark 值 → props
→ copyWith 参数 → copyWith 赋值 → lerp
```

漏了 `copyWith` / `lerp`，切主题时颜色不会过渡，甚至取到旧值。

## 4.18 组件用色

```dart
final colors = context.appColors;

Container(color: colors.surface, ...)
Text('...', style: TextStyle(color: colors.textPrimary))
```

- 不在 widget 里 import `app_palette.dart`。
- 不在 widget 里写 `Color(0x...)` / `Colors.white` / `Colors.grey`。
- 渐变、阴影、遮罩也用语义色（`LinearGradient(colors: [colors.primary, colors.primaryPressed])`）。
- 尺寸 / 圆角 / 间距走 `app_tokens.dart`（`Insets` / `Radii` / `ControlSize`），见
  [layout.md](layout.md) §4.5。

## 4.19 守卫与测试

```dart
// test/theme/color_discipline_test.dart
// 扫描 lib/**，除 app_palette.dart 外禁止 Color(0x / Colors.
```

- 新增主题字段后跑 `flutter test test/theme`。
- 关键页面可加 golden test（可选）；普通 widget test 至少要覆盖亮暗两套主题下能正常渲染。
- 视觉验收看真机：iOS 刘海 / 灵动岛、Android 状态栏、深色模式。

## 4.20 审查口诀

> 色值只进调色板，语义只进主题层；
> 组件只认 `context.appColors`；
> 命名用角色，不用颜色词；
> 亮暗两套都要给，`copyWith` / `lerp` 不能漏。
