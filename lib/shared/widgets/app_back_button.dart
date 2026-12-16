import 'package:flutter/material.dart';

/// 统一返回键：Material 默认 `←`（`maybePop`，避免路由栈空时误退）。
/// AppBar `leading: const AppBackButton()`。
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}
