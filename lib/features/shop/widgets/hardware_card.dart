import 'package:flutter/material.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../domain/entities/hardware.dart';

/// P07 硬件卡片：名称 + 归属标签（右上）+ 型号 + SN。
class HardwareCard extends StatelessWidget {
  const HardwareCard({super.key, required this.hardware, this.onTap});

  final ShopHardware hardware;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final ownershipLabel = switch (hardware.ownership) {
      HardwareOwnership.customer => context.l10n.shopOwnershipCustomer,
      HardwareOwnership.seito => context.l10n.shopOwnershipSeito,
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
                      color: colors.infoSurface,
                      borderRadius: BorderRadius.circular(Radii.sm),
                    ),
                    child: Text(
                      ownershipLabel,
                      style: TextStyle(
                        color: colors.info,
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
              Text(
                'SN: ${hardware.sn}',
                style: TextStyle(color: colors.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
