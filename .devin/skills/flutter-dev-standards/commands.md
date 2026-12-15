# 常用命令

> 《Flutter 开发规范》分册 · 返回索引：[SKILL.md](SKILL.md)
>
> 本册回答：装什么、跑什么、提交前检查什么。

## 9. 常用命令

```bash
# 依赖
flutter pub add flutter_bloc equatable
flutter pub add flutter_localizations --sdk=flutter
flutter pub add intl:any
flutter pub add dev:bloc_test dev:mocktail dev:bloc_lint

# bloc 官方 lint（规则集见 bloc.md §2.8）
dart pub global activate bloc_tools
bloc lint .

# 生成 l10n（改完 .arb 必跑）
flutter gen-l10n

# 静态检查
flutter analyze --fatal-warnings

# 单测（可指定文件；TDD 时反复跑这一条）
flutter test test/features/work_order/domain/state_machine_test.dart

# 覆盖率（门禁见 testing.md §6.5）
flutter test --coverage
lcov --summary coverage/lcov.info --fail-under-lines 85

# 只跑架构守卫
flutter test test/architecture

# 只跑回归用例
flutter test test/regression
```

提交前至少跑：

```bash
flutter gen-l10n && flutter analyze --fatal-warnings && bloc lint . && flutter test
```

CI 完整顺序见 [testing.md](testing.md) §6.10。
