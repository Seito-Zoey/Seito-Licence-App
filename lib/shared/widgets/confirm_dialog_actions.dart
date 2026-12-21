import 'package:flutter/material.dart';

import '../l10n/l10n_x.dart';
import '../theme/app_theme_colors.dart';
import '../theme/app_tokens.dart';

/// 统一确认对话框按钮条：贴底等宽分栏——取消（左，白底灰字）│ 确认（右，主题蓝底白字）。
/// 须配合 `AlertDialog(actionsPadding: EdgeInsets.zero)` 使用，才能贴齐弹窗底边。
/// 默认 `pop(false)` / `pop(true)`；可用 [onCancel]/[onConfirm]/[confirmLabel] 覆盖。
class ConfirmDialogActions extends StatelessWidget {
  const ConfirmDialogActions({
    super.key,
    this.confirmLabel,
    this.cancelLabel,
    this.onConfirm,
    this.onCancel,
  });

  final String? confirmLabel;
  final String? cancelLabel;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final l10n = context.l10n;
    return ClipRRect(
      // 与 dialogTheme 圆角（Radii.md）一致，切掉按钮条下两角
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(Radii.md),
      ),
      child: Container(
        height: ControlSize.button,
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.divider, width: 0.6)),
        ),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onCancel ?? () => Navigator.of(context).pop(false),
                child: Center(
                  child: Text(
                    cancelLabel ?? l10n.btnCancel,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.textRegular, fontSize: 15),
                  ),
                ),
              ),
            ),
            Container(width: 0.6, color: colors.divider),
            Expanded(
              child: Material(
                color: colors.primary,
                child: InkWell(
                  onTap: onConfirm ?? () => Navigator.of(context).pop(true),
                  child: Center(
                    child: Text(
                      confirmLabel ?? l10n.btnConfirm,
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
