import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// 统一返回键：Material 默认 `←`。
/// 优先走 `context.pop()`——页面嵌在 ShellRoute 内层 Navigator 时
/// `Navigator.maybePop` 只会作用在内层栈上，返回不到外层页面。
/// `context.pop()` 走 RouterDelegate，按路由栈整体退一层。
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed:
          onPressed ??
          () async {
            if (context.canPop()) {
              context.pop();
              return;
            }
            final popped = await Navigator.of(context).maybePop();
            // 双重兜底：任何一层都退不动时回今日 Call，
            // 避免嵌套 Navigator 状态下卡在页面上
            if (!popped && context.mounted) context.go('/');
          },
    );
  }
}
