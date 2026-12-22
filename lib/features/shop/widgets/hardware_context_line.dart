import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme_colors.dart';
import '../domain/entities/hardware.dart';

/// 硬件上下文标识：名称 + 型号 + SN。
/// P07 硬件卡进入的「查看」页（维修记录/合用零件）页首共用——
/// 这些页里硬件是上下文不是输入，只读展示。
class HardwareContextLine extends StatelessWidget {
  const HardwareContextLine({super.key, required this.hardware});

  final ShopHardware hardware;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // 撑满宽：父 Column 默认 center 会把 intrinsic 宽的子件整体居中
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hardware.name,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '${hardware.modelNo} · SN: ${hardware.sn}',
            style: TextStyle(color: colors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
