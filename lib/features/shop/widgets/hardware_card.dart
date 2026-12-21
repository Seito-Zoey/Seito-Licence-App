import 'package:flutter/material.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../domain/entities/hardware.dart';

/// P07 硬件卡片：分类 + 保養範圍（右上）+ 型号 + SN；Seito 借機额外标记。
class HardwareCard extends StatelessWidget {
  const HardwareCard({super.key, required this.hardware, this.onTap});

  final ShopHardware hardware;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isSeito = hardware.ownership == HardwareOwnership.seito;
    final warrantyLabel = switch (hardware.warrantyScope) {
      WarrantyScope.partsAndLabour =>
        context.l10n.shopWarrantyPartsAndLabour,
      WarrantyScope.labourOnly => context.l10n.shopWarrantyLabourOnly,
    };

    return Card(
      margin: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Insets.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      hardware.name,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Insets.sm,
                      vertical: Insets.xs,
                    ),
                    decoration: BoxDecoration(
                      color: hardware.warrantyScope == WarrantyScope.labourOnly
                          ? colors.infoSurface
                          : colors.successSurface,
                      borderRadius: BorderRadius.circular(Radii.sm),
                    ),
                    child: Text(
                      warrantyLabel,
                      style: TextStyle(
                        color: hardware.warrantyScope == WarrantyScope.labourOnly
                            ? colors.info
                            : colors.success,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Insets.sm),
              Text(
                hardware.modelNo,
                style: TextStyle(color: colors.textRegular, fontSize: 13),
              ),
              const SizedBox(height: Insets.xs),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'SN: ${hardware.sn}',
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (isSeito)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Insets.sm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: colors.divider),
                        borderRadius: BorderRadius.circular(Radii.sm),
                      ),
                      child: Text(
                        context.l10n.shopOwnershipSeito,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
