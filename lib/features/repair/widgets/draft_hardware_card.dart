import 'dart:io';

import 'package:flutter/material.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../domain/entities/draft_hardware.dart';
import '../domain/entities/draft_photo.dart';

/// P12 已维修硬件卡片：缩图 + 型号/SN/维修问题 + 右下状态标签（绿已完/红未完）。
class DraftHardwareCard extends StatelessWidget {
  const DraftHardwareCard({super.key, required this.hardware, this.onTap});

  final DraftHardware hardware;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final thumb = hardware.photos[PhotoCategory.machine]?.firstOrNull;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Insets.md),
          child: Row(
            children: [
              _Thumb(path: thumb?.localPath),
              const SizedBox(width: Insets.md),
              Expanded(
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
                      hardware.modelNo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.textRegular, fontSize: 12),
                    ),
                    Text(
                      'SN: ${hardware.sn}',
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    if (hardware.problem != null &&
                        hardware.problem!.isNotEmpty)
                      Text(
                        hardware.problem!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.textRegular,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Insets.sm,
                  vertical: Insets.xs,
                ),
                decoration: BoxDecoration(
                  color: hardware.finished
                      ? colors.successSurface
                      : colors.dangerSurface,
                  borderRadius: BorderRadius.circular(Radii.sm),
                ),
                child: Text(
                  hardware.finished
                      ? context.l10n.repairStatusFinished
                      : context.l10n.repairStatusUnfinished,
                  style: TextStyle(
                    color: hardware.finished ? colors.success : colors.danger,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: colors.infoSurface,
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      clipBehavior: Clip.antiAlias,
      child: path == null
          ? Icon(
              Icons.photo_camera_outlined,
              color: colors.textSecondary,
              size: 22,
            )
          : Image.file(File(path!), fit: BoxFit.cover),
    );
  }
}
