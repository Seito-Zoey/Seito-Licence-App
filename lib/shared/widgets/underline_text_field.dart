import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme_colors.dart';
import '../theme/app_tokens.dart';

/// 下划线风格输入框：图标 + 文字垂直居中对齐。
///
/// 自绘下划线 + Row 居中对齐：图标与文字中线由布局保证对齐，
/// 不用 InputDecorator 的 prefixIcon（它按「文字+padding」区域
/// 居中，padding 一变图标文字就错位）。
/// 聚焦时下划线高亮主题色，内部管理 FocusNode（也可外部传入）。
class UnderlineTextField extends StatefulWidget {
  const UnderlineTextField({
    super.key,
    required this.icon,
    this.controller,
    this.focusNode,
    this.hintText,
    this.enabled,
    this.autofocus = false,
    this.keyboardType,
    this.maxLength,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
  });

  /// 前导图标（`ControlSize.icon` + `textSecondary`）。
  final IconData icon;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final bool? enabled;
  final bool autofocus;
  final TextInputType? keyboardType;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<UnderlineTextField> createState() => _UnderlineTextFieldState();
}

class _UnderlineTextFieldState extends State<UnderlineTextField> {
  final _ownFocus = FocusNode();

  FocusNode get _focus => widget.focusNode ?? _ownFocus;

  @override
  void dispose() {
    _ownFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AnimatedBuilder(
      animation: _focus,
      builder: (context, _) => Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              // 聚焦输入时下划线高亮主题色
              color: _focus.hasFocus ? colors.primary : colors.border,
            ),
          ),
        ),
        padding: const EdgeInsets.only(bottom: Insets.md),
        child: Row(
          // 全局约定：输入框与图标一律垂直居中（图标 24 > 文字行高，
          // 底边对齐会显得图标偏高）
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              widget.icon,
              size: ControlSize.icon,
              color: colors.textSecondary,
            ),
            const SizedBox(width: Insets.sm),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                enabled: widget.enabled,
                autofocus: widget.autofocus,
                keyboardType: widget.keyboardType,
                maxLength: widget.maxLength,
                inputFormatters: widget.inputFormatters,
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  counterText: '',
                  hintText: widget.hintText,
                ),
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
