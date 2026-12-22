import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../shared/barcode/barcode_photo_analyzer.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/logging/app_logger.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../shop/domain/entities/hardware.dart';
import '../../shop/domain/repositories/shop_repository.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../bloc/repair_draft_bloc.dart';
import '../bloc/repair_draft_event.dart';
import '../bloc/repair_draft_state.dart';
import '../../../shared/widgets/settings_menu_button.dart';
import '../../../shared/widgets/confirm_dialog_actions.dart';
import '../../../shared/widgets/app_back_button.dart';

/// P13 新增维修硬件：拍/选 Barcode 照片 → 识别 SN →
/// 查店舖硬件带出型号/归属 →「記錄到硬件清單」（默认紅色「未完」）。
/// Seito Equipment 的 SN 命中時提示归属（P14 借机选项在工作页借機 tab）。
class AddHardwarePage extends StatefulWidget {
  const AddHardwarePage({super.key, required this.job});

  final Job job;

  @override
  State<AddHardwarePage> createState() => _AddHardwarePageState();
}

class _AddHardwarePageState extends State<AddHardwarePage> {
  final _snCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  static const _log = DevAppLogger();

  HardwareOwnership _ownership = HardwareOwnership.customer;
  String? _hint; // 識別成功 / 未識別提示
  bool _recognizing = false; // Barcode 识别中（照片切块重试可能耗时数秒）

  @override
  void dispose() {
    _snCtrl.dispose();
    _modelCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndScan(ImageSource source) async {
    // 拍照前先出「凑近条码」动画提示——条码太小是识别失败主因
    if (source == ImageSource.camera) {
      final go = await showDialog<bool>(
        context: context,
        builder: (_) => const _BarcodeCloseHint(),
      );
      if (go != true || !mounted) return;
    }
    final file = await ImagePicker().pickImage(source: source);
    if (file == null || !mounted) return;
    setState(() {
      _recognizing = true;
      _hint = null;
    });
    String? sn;
    try {
      sn = await BarcodePhotoAnalyzer.analyze(file.path);
      if (!mounted) return;
      _log.info('repair.sn_scan_result', {'sn': sn ?? 'null'});
      if (sn != null && sn.isNotEmpty) {
        _snCtrl.text = sn;
        // 反查失败不阻塞录入：SN 已填，只落日志
        await _lookup(sn);
      }
    } finally {
      // 任何路径都必须复位——否则两个扫描按钮永久置灰
      if (mounted) setState(() => _recognizing = false);
    }
    setState(
      () => _hint = sn == null || sn.isEmpty
          ? context.l10n.repairAddHwNotDetected
          : context.l10n.repairAddHwSnDetected,
    );
  }

  /// 用 SN 反查店舖登记硬件，带出型号/名称/归属。失败静默（不阻塞录入）。
  Future<void> _lookup(String sn) async {
    final List<ShopHardware> list;
    try {
      list = await context.read<ShopRepository>().fetchShopHardware(
        widget.job.shopCode ?? widget.job.jobId,
      );
    } catch (e) {
      _log.warn('repair.sn_lookup_error', {'err': '$e'});
      return;
    }
    if (!mounted) return;
    final hw = list.where((h) => h.sn == sn).firstOrNull;
    if (hw != null) {
      _modelCtrl.text = hw.modelNo;
      _nameCtrl.text = hw.name;
      setState(() => _ownership = hw.ownership);
    }
  }

  void _record() {
    final sn = _snCtrl.text.trim();
    if (sn.isEmpty) {
      setState(() => _hint = context.l10n.repairAddHwSnRequired);
      return;
    }
    // 边界：同一 SN 只允许进清单一次（大小写不敏感）
    final state = context.read<RepairDraftBloc>().state;
    final duplicated =
        state is RepairDraftReady &&
        state.draft.hardwares.any(
          (h) => h.sn.toLowerCase() == sn.toLowerCase(),
        );
    if (duplicated) {
      setState(() => _hint = context.l10n.repairAddHwDuplicate);
      return;
    }
    if (_ownership == HardwareOwnership.seito) {
      _showSeitoDialog();
      return;
    }
    _commit(takeBackLend: false);
  }

  /// P14：Seito Equipment 专用画面——「是否需要收回借機」/「開始維修暫借機」。
  Future<void> _showSeitoDialog() async {
    final takeBack = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.repairAddHwSeito),
        content: Text(dialogContext.l10n.repairSeitoQuestion),
        actionsPadding: EdgeInsets.zero,
        actions: [
          ConfirmDialogActions(
            confirmLabel: dialogContext.l10n.repairSeitoRepairLend,
            cancelLabel: dialogContext.l10n.repairSeitoTakeBack,
            onCancel: () => Navigator.of(dialogContext).pop(true),
            onConfirm: () => Navigator.of(dialogContext).pop(false),
          ),
        ],
      ),
    );
    if (takeBack == null || !mounted) return;
    _commit(takeBackLend: takeBack);
  }

  void _commit({required bool takeBackLend}) {
    final sn = _snCtrl.text.trim();
    context.read<RepairDraftBloc>().add(
      RepairHardwareAdded(
        sn: sn,
        modelNo: _modelCtrl.text.trim().isEmpty ? '—' : _modelCtrl.text.trim(),
        name: _nameCtrl.text.trim().isEmpty ? sn : _nameCtrl.text.trim(),
        ownership: _ownership,
        takeBackLend: takeBackLend,
      ),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.repairAddHwTitle),
        actions: const [SettingsMenuButton()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Insets.lg),
          children: [
            Text(
              context.l10n.repairAddHwHint,
              style: TextStyle(color: colors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: Insets.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _recognizing
                        ? null
                        : () => _pickAndScan(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(context.l10n.repairPhotoGallery),
                  ),
                ),
                const SizedBox(width: Insets.xs),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _recognizing
                        ? null
                        : () => _pickAndScan(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: Text(context.l10n.repairPhotoCamera),
                  ),
                ),
              ],
            ),
            if (_recognizing)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Insets.sm),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: Insets.xs),
                    Text(
                      context.l10n.repairAddHwRecognizing,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              )
            else if (_hint != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Insets.sm),
                child: Text(
                  _hint!,
                  style: TextStyle(
                    color: _hint == context.l10n.repairAddHwSnDetected
                        ? colors.success
                        : colors.warning,
                    fontSize: 13,
                  ),
                ),
              ),
            const SizedBox(height: Insets.xs),
            TextField(
              controller: _snCtrl,
              decoration: InputDecoration(
                labelText: context.l10n.repairAddHwSn,
                isDense: true,
              ),
              onChanged: _lookup,
            ),
            const SizedBox(height: Insets.sm),
            TextField(
              controller: _modelCtrl,
              decoration: InputDecoration(
                labelText: context.l10n.repairAddHwModelNo,
                isDense: true,
              ),
            ),
            const SizedBox(height: Insets.sm),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: context.l10n.repairAddHwName,
                isDense: true,
              ),
            ),
            if (_ownership == HardwareOwnership.seito)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Insets.sm),
                child: Container(
                  padding: const EdgeInsets.all(Insets.md),
                  decoration: BoxDecoration(
                    color: colors.infoSurface,
                    borderRadius: BorderRadius.circular(Radii.sm),
                  ),
                  child: Text(
                    context.l10n.repairAddHwSeito,
                    style: TextStyle(
                      color: colors.info,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: Insets.lg),
            FilledButton(
              onPressed: _record,
              child: Text(context.l10n.repairAddHwRecord),
            ),
          ],
        ),
      ),
    );
  }
}

/// 拍照前的动画提示：条码图标从小到大放大（模拟凑近），
/// 1.4s 后自动放行进入相机；点击可跳过。
class _BarcodeCloseHint extends StatefulWidget {
  const _BarcodeCloseHint();

  @override
  State<_BarcodeCloseHint> createState() => _BarcodeCloseHintState();
}

class _BarcodeCloseHintState extends State<_BarcodeCloseHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    unawaited(
      _anim.forward().then((_) {
        if (mounted) Navigator.of(context).pop(true);
      }),
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(true),
      child: Dialog(
        backgroundColor: colors.surface,
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: CurvedAnimation(
                  parent: _anim,
                  curve: Curves.easeInOut,
                ).drive(Tween(begin: 0.4, end: 1.0)),
                child: Icon(
                  Icons.document_scanner_outlined,
                  size: 72,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: Insets.md),
              Text(
                context.l10n.repairPhotoCloseHint,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textPrimary, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
