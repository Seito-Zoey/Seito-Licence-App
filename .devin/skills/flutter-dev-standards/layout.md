# 布局与自适应（Layout）

> 《Flutter 开发规范》分册 · 返回索引：[SKILL.md](SKILL.md)
>
> 本册回答：没有设计稿时怎么定尺寸、哪些固定哪些自适应、Android/iOS 双端怎么排。

## 4.4 原则：约束驱动，不用适配插件

1. **不引入 `flutter_screenutil`** 这类按屏宽缩放的插件。Flutter 的布局本来就是
   约束驱动：父级给约束，子级在约束内决定大小。
2. **尺寸用逻辑像素（dp）**。Flutter 自动按设备像素比换算，不需要自己乘系数。
3. **固定的是控件，弹性的是内容**：导航栏、按钮、输入框、图标高度固定；
   文本、卡片、列表内容、剩余空间用 `Expanded` / `Flexible` 吃掉。
4. **看约束，不看设备**：页面内部用 `LayoutBuilder`（父级约束），App 壳层用
   `MediaQuery.sizeOf`（整个窗口）；不要用 `Platform.isAndroid`、`OrientationBuilder`
   或「是不是平板」来决定布局。
5. **不锁竖屏**。官方 best practice 明确不建议锁方向；横屏/分屏/折叠屏都要能看。

### `sizeOf` 与 `LayoutBuilder` 怎么选

| 场景 | 用哪个 |
|---|---|
| 页面 / 组件内部按可用宽度排版 | `LayoutBuilder`（首选） |
| App 壳层决定底部导航 / 侧边栏 | `MediaQuery.sizeOf` 或根部 `LayoutBuilder` |
| 键盘遮挡 | `MediaQuery.viewInsetsOf` + `resizeToAvoidBottomInset` |
| 刘海 / 状态栏 / home indicator | `SafeArea`（内部就是 `paddingOf`） |
| 系统文字缩放 | `MediaQuery.textScalerOf` |
| ❌ 禁止 | `MediaQuery.of(context).size` |

> **`sizeOf` 不贵，贵的是 `MediaQuery.of`。**
> `MediaQuery.sizeOf` 只订阅 `size` 一个 aspect，底层是 `InheritedModel`，只有窗口尺寸
> 真的变化（旋转、分屏、折叠）才重建；键盘弹出改的是 `viewInsets`，不会触发它。
> 官方原文：*MediaQuery contains a lot of data, but if you're only interested in the size
> property, it's more efficient to use the `sizeOf` method.*
>
> 但页面内部仍优先 `LayoutBuilder`：它读父级给的约束，不依赖整个窗口，也不会因为窗口
> 尺寸变化而重建。`sizeOf` 只适合「整个 App 的形态」这种全局判断。

官方依据：

- [Adaptive & responsive design · General approach](https://docs.flutter.dev/ui/adaptive-responsive/general)
- [Best practices](https://docs.flutter.dev/ui/adaptive-responsive/best-practices)
- [SafeArea & MediaQuery](https://docs.flutter.dev/ui/adaptive-responsive/safearea-mediaquery)

## 4.5 固定 vs 自适应

| 类型 | 固定（token） | 自适应 |
|---|---|---|
| 顶部导航 | `AppBar` 默认 56；自定义 `toolbarHeight` | 标题文字、右侧动作按钮 |
| 底部导航 | `NavigationBar` 默认 80；`BottomNavigationBar` 56 | 中间内容区 `Expanded` |
| 按钮 / 输入 | 高 48（紧凑）/ 56（主操作） | 宽度用 `Expanded` 或 `Flexible` |
| 图标 / 头像 | 24 / 40 / 48 | 图片用 `AspectRatio` 或 `BoxFit.cover` |
| 列表行 | 56（单行）/ 72（双行） | 文本、副标题、右侧箭头 |
| 间距 | 4 / 8 / 12 / 16 / 24 / 32 | 大屏留白（`ConstrainedBox` 限宽） |
| 圆角 | 8 / 12 / 16 | — |

判断标准：

- **交互目标固定**：按钮、开关、输入框、导航栏，必须稳定可点（≥ 48×48）。
- **内容弹性**：文本、图片、列表、表单，跟随剩余空间伸缩。
- **容器限宽**：大屏上不要让内容横向拉满，用 `ConstrainedBox(maxWidth: 600~720)` + `Center`。

### 港风间距约定（本项目密度基准）

以香港主流 App（八达通 / iAM Smart / 银行类）的紧凑密度为基准，间距语义固定：

| 语义 | token | 值 | 用在哪 |
|---|---|---|---|
| 页面外边距 | `Insets.lg` | 16 | `ListView`/`Padding` 页级四周 |
| 卡片内边距 | `Insets.md` | 12 | `Card`/装饰 `Container` 的内 `padding` |
| 区块间隔 | `Insets.lg` | 16 | 相邻区块/字段组之间 |
| 表单字段间距 | `Insets.md` | 12 | 相邻 `TextField` 之间（`isDense`） |
| 行间间距 | `Insets.sm` | 8 | 卡片内相邻信息行 |
| 行内元素间距 | `Insets.xs` | 4 | 图标-文字、标签-值 |
| 列表项间距 | `Insets.xs`/`sm` | 4/8 | 卡片 `margin: symmetric(vertical)` |
| 底部动作条 | `BottomActionBar` | — | 页底按钮区统一走该组件（白底+0.6px 顶线） |

校验：页面里出现 `EdgeInsets.all(Insets.lg)` 且是**卡片内** `padding` 即为违规；
页级 `padding` 用 `lg` 是对的，不要混为一谈。登录/会话页是例外（留白更多，
`Insets.xl` 允许）。

### 最小设计 token（没有设计稿时）

先定一套最小 token，放在 `lib/app/ui/`，组件只引用 token，不写字面量：

```dart
abstract final class Insets {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class ControlSize {
  static const appBar = 56.0;
  static const navBar = 80.0;
  static const button = 48.0;
  static const buttonLarge = 56.0;
  static const input = 48.0;
  static const listItem = 64.0;
  static const icon = 24.0;
  static const touchTarget = 48.0;
}
```

> 优先用 Material 默认高度（`AppBar` 56、`NavigationBar` 80），不要自己发明一套；
> 需要自定义时引用 token，而不是在页面里写 `height: 56`。

## 4.6 标准页面骨架

```dart
Scaffold(
  appBar: AppBar(
    title: Text(context.l10n.workOrderTitle),
    // toolbarHeight 默认 56，不要随便改
  ),
  body: SafeArea(
    child: Column(
      children: [
        const _PageHeader(height: ControlSize.listItem),
        const Expanded(child: _Content()),        // 中间内容自适应
        const _BottomActionBar(height: ControlSize.buttonLarge),
      ],
    ),
  ),
  bottomNavigationBar: NavigationBar(
    height: ControlSize.navBar,                  // 固定
    destinations: const [...],
  ),
)
```

四条要点：

1. **`Scaffold.body` 本身就是弹性区域**，不要再包一层 `Expanded`。
2. **`bottomNavigationBar` 在 body 之外**，高度固定；键盘弹出时由
   `resizeToAvoidBottomInset`（默认 true）处理。
3. **`SafeArea` 包 body**，不要包整个 `Scaffold`（否则 AppBar 也会被 inset）。
4. 页面内部要「头 + 内容 + 底」时，用 `Column` + `Expanded`，不要用固定高度算减法。

## 4.7 常用布局工具

| 需求 | 用法 |
|---|---|
| 吃掉剩余空间 | `Expanded` / `Flexible` |
| 按比例分 | `Expanded(flex: 2)` / `FractionallySizedBox` |
| 固定间距 | `SizedBox(width: Insets.lg)` |
| 弹性间距 | `Spacer()` |
| 固定宽高比 | `AspectRatio(aspectRatio: 16 / 9)` |
| 限制最大宽度 | `ConstrainedBox(maxWidth: 600)` + `Center` |
| 自动换行 | `Wrap(spacing: Insets.sm, runSpacing: Insets.sm)` |
| 局部断点 | `LayoutBuilder` |
| 滚动 | `ListView` / `CustomScrollView` |
| 叠层 | `Stack` + `Positioned` |

### 典型：左图标 + 右文本

```dart
Row(
  children: [
    const Icon(Icons.build, size: ControlSize.icon), // 固定
    const SizedBox(width: Insets.md),
    Expanded(                                          // 自适应
      child: Text(
        order.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    ),
  ],
)
```

### 典型：图标 + 输入框（垂直居中）

输入框与图标/按钮同排时**一律 `CrossAxisAlignment.center`**（全局约定，
不要用 `.end` 底边对齐——图标 `ControlSize.icon` 比文字行高高，
底边对齐视觉上图标偏浮）：

```dart
Row(
  crossAxisAlignment: CrossAxisAlignment.center, // 显式写，不靠默认值
  children: [
    const Icon(Icons.search, size: ControlSize.icon),
    const SizedBox(width: Insets.sm),
    Expanded(child: TextField(...)),   // 或 UnderlineTextField（内部已居中）
    const SizedBox(width: Insets.sm),
    FilledButton(style: ..., child: ...), // 行内按钮见 §4.11 的 minimumSize 坑
  ],
)
```

字段高度会随 label/错误态变化：兄弟控件对齐的是字段**整体中线**，
不要手写 `padding` 偏移去凑输入盒的视觉中线。

### 典型：大屏限宽

```dart
Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 720),
    child: content,
  ),
)
```

## 4.8 断点：按窗口宽度，不按设备

Material 建议：

| 窗口宽度 | 布局 |
|---|---|
| `< 600`（compact） | 底部导航 `NavigationBar` |
| `600–839`（medium） | 侧边 `NavigationRail` |
| `>= 840`（expanded） | rail + 双栏（列表 + 详情） |

```dart
LayoutBuilder(
  builder: (context, constraints) {
    final width = constraints.maxWidth;
    if (width < 600) return const _CompactLayout();
    if (width < 840) return const _MediumLayout();
    return const _ExpandedLayout();
  },
)
```

- 手机主要落在 compact；平板、横屏、分屏会进 medium/expanded。
- **不要用 `OrientationBuilder` 在页面顶层切布局**（官方明确不建议）。
- **不要判断「是不是平板」**，判断当前可用宽度。

## 4.9 安全区、键盘、文字缩放

- `SafeArea` 包 body，处理刘海、灵动岛、home indicator。
- 需要精确控制时用 `MediaQuery.paddingOf(context)`、`MediaQuery.viewInsetsOf(context)`。
- 表单页：`SingleChildScrollView` + `Scaffold(resizeToAvoidBottomInset: true)`；
  需要跟随键盘时用 `viewInsetsOf`。
- **尊重系统文字缩放**：不要用固定高度包多行文本；用 `maxLines` + `overflow`；
  `FittedBox` 只用于单行标签，不要缩正文。
- 触控目标 ≥ 48×48（Material 最小触控尺寸）。

## 4.10 双端（Android / iOS）

- 基础用 Material 3；iOS 的原生感用 `.adaptive` 组件：
  - `Switch.adaptive`、`Slider.adaptive`、`CircularProgressIndicator.adaptive`
  - `showAdaptiveDialog`、`CupertinoPageRoute`（或 `PageTransitionsTheme`）
- **不要按平台改尺寸**。`Platform.isIOS` 只用来改交互习惯（返回手势、弹窗样式、日期选择器），
  不用来改高度/宽度。
- 底部导航：要完全原生可用 `CupertinoTabBar`；统一 Material 也符合官方允许的范围，
  但同一 App 内不要混用两套导航风格。
- 状态栏样式用 `SystemUiOverlayStyle`；字体走 `Theme`，不要硬编码字体族。

## 4.11 禁止清单

- ❌ `flutter_screenutil` 的 `.w` / `.h` / `.r` / `.sp`
- ❌ `MediaQuery.of(context).size.width * 0.8` 这类屏宽系数
- ❌ 用 `Platform.isAndroid` / `OrientationBuilder` 决定布局尺寸
- ❌ 给含文本的容器写死高度（文字放大就溢出）
- ❌ `IntrinsicHeight` 放在长列表里（O(n²)）
- ❌ 大屏横向拉满（用 `ConstrainedBox` 限宽）
- ❌ 锁死竖屏
- ❌ 用 `FittedBox` 缩正文
- ❌ 在组件里写 `height: 56` 这类字面量（走 token）
- ❌ `FilledButton` 裸放 `Row` 等非约束宽容器——主题 `minimumSize` 是
  `Size.fromHeight`（宽=∞，用于撑满全宽），无界宽下布局崩溃
  （`w=Infinity` 断言）。行内按钮须覆盖有限 `minimumSize`
  （例：`Size(0, ControlSize.buttonMd)` + `tapTargetSize: shrinkWrap`，
  见 `otp_login_form.dart`）或包 `Expanded`

## 4.12 布局测试

Widget test 至少在三种尺寸下跑：

```dart
Future<void> pumpAt(
  WidgetTester tester,
  Widget child,
  Size size,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(child);
}
```

- 尺寸：`360×640`（小屏）、`390×844`（主流）、`768×1024`（平板/分屏）。
- 文字缩放：`1.0` / `1.3` / `2.0` 下不溢出（`tester.platformDispatcher.textScaleFactorTestValue`）。
- 真机检查：刘海、home indicator、键盘、横屏。
- 关键页面可加 golden test（可选）。

## 4.13 审查口诀

> 固定的是控件，弹性的是内容；
> 导航栏定高，内容区 `Expanded`；
> 看约束不看设备，看窗口不看方向；
> 文字不塞死高度，大屏不留一条线。
