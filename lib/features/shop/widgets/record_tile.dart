import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../domain/entities/repair_record.dart';

/// P08/P11 记录卡片：时间 + 單號 + 摘要。
class RecordTile extends StatelessWidget {
  const RecordTile({super.key, required this.record, this.onTap});

  final RepairRecord record;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: ListTile(
        onTap: onTap,
        title: Text(
          record.recordNo,
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: Insets.xs),
            Text(
              DateFormat('yyyy-MM-dd HH:mm').format(record.repairAt),
              style: TextStyle(color: colors.textSecondary, fontSize: 12),
            ),
            if (record.hardwareName != null)
              Text(
                record.hardwareName!,
                style: TextStyle(color: colors.textRegular, fontSize: 12),
              ),
            Text(
              record.summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: colors.textRegular, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
