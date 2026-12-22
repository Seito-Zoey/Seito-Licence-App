import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../domain/entities/repair_record.dart';
import 'record_tile.dart';

/// 维修记录列表：P08 SN 查询结果与 P11 店铺记录共用。
/// 空列表居中提示，否则 RecordTile 列表 → /job/:jobId/shop/record/:recordId。
class RepairRecordList extends StatelessWidget {
  const RepairRecordList({
    super.key,
    required this.records,
    required this.jobId,
    required this.emptyText,
  });

  final List<RepairRecord> records;
  final String? jobId;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (records.isEmpty) {
      return Center(
        child: Text(
          emptyText,
          style: TextStyle(color: colors.textSecondary, fontSize: 14),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
      itemCount: records.length,
      itemBuilder: (context, i) => RecordTile(
        record: records[i],
        onTap: () =>
            context.push('/job/$jobId/shop/record/${records[i].recordId}'),
      ),
    );
  }
}
