import 'package:flutter/material.dart';

import '../../../shared/format/date_time_format.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../domain/entities/repair_record.dart';

/// P08/P11 记录卡片：左上日期時間、右上單號、左下維修內容摘要（PRD §4.2）。
class RecordTile extends StatelessWidget {
  const RecordTile({super.key, required this.record, this.onTap});

  final RepairRecord record;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.md),
        child: Padding(
          padding: const EdgeInsets.all(Insets.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      fmtDateTime(record.repairAt),
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  // RM 遥控单小标：P08 混合列表无 tab，靠标记区分现场单
                  if (record.type == RecordType.remote) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Insets.xs,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: colors.info),
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                      // 图标与文字同行一律垂直居中（字形中线对齐）
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.settings_remote_outlined,
                            size: 12,
                            color: colors.info,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            context.l10n.shopRecordsTabRemote,
                            style: TextStyle(
                              color: colors.info,
                              fontSize: 10,
                              height: 1.0,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Insets.xs),
                  ],
                  Text(
                    record.recordNo,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (record.hardwareName != null)
                Padding(
                  padding: const EdgeInsets.only(top: Insets.xs),
                  child: Text(
                    record.hardwareName!,
                    style: TextStyle(color: colors.textRegular, fontSize: 12),
                  ),
                ),
              const SizedBox(height: Insets.xs),
              Text(
                record.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.textRegular, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
