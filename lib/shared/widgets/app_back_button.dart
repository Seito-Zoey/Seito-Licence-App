import 'package:flutter/material.dart';

/// 统一返回键：`<` 图标（替代 Material 默认的 ←）。
/// AppBar `leading: const AppBackButton()`；深页默认 maybePop。
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.chevron_left),
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}
