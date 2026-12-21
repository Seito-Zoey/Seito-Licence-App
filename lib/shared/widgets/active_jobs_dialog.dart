import 'package:flutter/material.dart';

import '../../features/today_jobs/domain/entities/job.dart';
import '../l10n/l10n_x.dart';
import '../theme/app_theme_colors.dart';
import '../theme/app_tokens.dart';
import 'confirm_dialog_actions.dart';

/// 「一人一单」阻断弹窗：列出名下在途工单，只能关闭或前往第一张在途单。
/// 用在 JobDetailBloc / ArrivalBloc 的 Blocked 态；返回 true = 前往該單。
class ActiveJobsDialog extends StatelessWidget {
  const ActiveJobsDialog({super.key, required this.activeJobs});

  final List<Job> activeJobs;

  /// 弹层并返回是否点「前往該單」；调用方负责导航与状态复位。
  static Future<bool> show(BuildContext context, List<Job> activeJobs) async =>
      (await showDialog<bool>(
        context: context,
        builder: (_) => ActiveJobsDialog(activeJobs: activeJobs),
      )) ??
      false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AlertDialog(
      title: Text(context.l10n.activeJobTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.activeJobMessage),
          const SizedBox(height: Insets.sm),
          for (final j in activeJobs)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Insets.xs),
              child: Text(
                '${j.jobNo} ${j.shopName}',
                style: TextStyle(color: colors.textRegular, fontSize: 13),
              ),
            ),
        ],
      ),
      actionsPadding: EdgeInsets.zero,
      actions: [
        ConfirmDialogActions(confirmLabel: context.l10n.activeJobGoTo),
      ],
    );
  }
}
