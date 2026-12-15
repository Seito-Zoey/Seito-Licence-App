# 架构与分层

> 《Flutter 开发规范》分册 · 返回索引：[SKILL.md](SKILL.md)
>
> 本册回答：代码放哪、谁能 import 谁、feature 之间怎么协作。

## 1. 目录与依赖方向

### 1.1 目标结构（feature-first + 三层）

```
lib/
├── main.dart
├── app/
│   ├── app.dart                 # MaterialApp / 主题 / l10n 装配
│   ├── router.dart              # 路由表（GoRouter 或 Navigator 2.0）
│   └── di.dart                  # Repository / UseCase 的装配入口
├── shared/                      # 公共组件 / 数据源 / 主题（等价于传统 core/）
│   ├── error/                   # FailureCode、领域异常基类
│   ├── logging/                 # AppLogger 接口（Domain 只依赖接口）
│   ├── network/                 # Dio/Http 封装、拦截器
│   ├── theme/                   # AppTheme、颜色/间距 token
│   ├── widgets/                 # 通用组件（AppTextField、PrimaryButton…）
│   └── utils/                   # 纯工具（无业务）
├── features/
│   ├── auth/                    # 一个业务能力 = 一个 feature
│   │   ├── bloc/                # auth_bloc / _event / _state
│   │   ├── views/               # login_page.dart
│   │   ├── widgets/             # login_view.dart / login_form.dart
│   │   ├── domain/              # 可选：entities / repositories / usecases
│   │   └── data/                # 可选：datasources / dto / repositories
│   └── work_order/
│       ├── bloc/
│       ├── views/
│       ├── widgets/
│       ├── domain/
│       └── data/
└── l10n/
    ├── app_en.arb
    ├── app_zh_TW.arb
    ├── app_zh_CN.arb
    └── generated/               # gen-l10n 产物（提交进仓库）
```

> 本项目用 `shared/` 替代传统 `core/`；feature 内用 `bloc / views / widgets` 平铺，
> 不强制 `presentation/` 中间层。`domain` / `data` 按需创建（登录这种无接口的功能可先只放
> `bloc / views / widgets`，但**接口抽象要提前留好**）。

### 1.2 依赖方向（单向，不许反向）

```
presentation ──→ domain ←── data
      │            ↑
      └── core ────┘
```

| 层 | 可以 import | 禁止 import |
|---|---|---|
| `bloc / views / widgets` | `domain`、`shared`、`flutter_bloc` | `data`（实现类）、别的 feature 的 views/widgets |
| `domain` | `shared`、Dart 标准库 | `package:flutter/*`、`data`、`bloc/views/widgets` |
| `data` | `domain`、`shared`、网络/存储库 | `bloc/views/widgets`、`package:flutter/widgets.dart` |

补充四条：

- **feature 之间不许互相 import `data` / `views` / `widgets`**。需要协作时，要么下沉到 `shared`，
  要么在 `app/` 层用一个 Bloc 同时注入两个 UseCase 来编排。
- **Bloc 之间不许互相依赖**：不允许 A 注入 B、也不允许监听 B 的 stream 再 `add`
  （官方架构明确禁止，见 [bloc.md](bloc.md) §2.9）。
- `data/dto` 只活在 `data` 内部，转成 `domain/entities` 后才能出层。
- 推送（FCM/APNs）收到新工单：`PushDataSource` → `WorkOrderRepositoryImpl` → 本地落库 →
  Bloc 通过 `WatchWorkOrders` 拿到更新。**不许**让推送回调直接 `bloc.add`。

### 1.3 层间数据形状

- `data/dto` 只描述接口字段，**不许**把 DTO 直接塞进 State 或 Domain。
- 出 `data` 前转成 `domain/entities`；`domain` 不认 JSON、不认 HTTP。
- `bloc / views / widgets` 只消费 `domain` 实体与 `shared/error` 的 `Failure`，不反向污染。
- **跨 feature 共享的实体放 `shared/entities/`**（例如 `User`），不要为了复用让一个 feature
  去 import 另一个 feature 的 `domain`。有测试守着：`test/architecture/feature_isolation_test.dart`。
- **Mock 仓库**：文件名 `fake_<feature>_repository.dart`，文件头必须写
  `// MOCK DATA — ...`，接入真实接口时替换成 `Http<Feature>Repository`。
  有测试守着：`test/architecture/mock_marker_test.dart`。

### 1.4 什么时候加新 feature

1. 新目录 `lib/features/<name>/`，按 `data / domain / presentation` 三件套建。
2. 在 `app/di.dart` 注册 Repository。
3. 在 `app/router.dart` 注册页面。
4. 按 [testing.md](testing.md) 先写状态机 / UseCase 的失败测试。
