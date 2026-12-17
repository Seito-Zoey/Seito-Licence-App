import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../shop/domain/entities/hardware.dart';
import '../../shop/domain/repositories/shop_repository.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../bloc/repair_draft_bloc.dart';
import '../bloc/repair_draft_event.dart';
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
  HardwareOwnership _ownership = HardwareOwnership.customer;
  String? _hint; // 識別成功 / 未識別提示

  @override
  void dispose() {
    _snCtrl.dispose();
    _modelCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndScan(ImageSource source) async {
    final file = await ImagePicker().pickImage(source: source);
    if (file == null || !mounted) return;
    final result = await MobileScannerController().analyzeImage(file.path);
    final sn = result?.barcodes.firstOrNull?.rawValue;
    if (sn == null || sn.isEmpty) {
      setState(() => _hint = context.l10n.repairAddHwNotDetected);
      return;
    }
    _snCtrl.text = sn;
    await _lookup(sn);
    if (mounted) {
      setState(() => _hint = context.l10n.repairAddHwSnDetected);
    }
  }

  /// 用 SN 反查店舖登记硬件，带出型号/名称/归属。
  Future<void> _lookup(String sn) async {
    final repo = context.read<ShopRepository>();
    final list = await repo.fetchShopHardware(
      widget.job.shopCode ?? widget.job.jobId,
    );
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
    if (sn.isEmpty) return;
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
                    onPressed: () => _pickAndScan(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: Text(context.l10n.repairPhotoCamera),
                  ),
                ),
                const SizedBox(width: Insets.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickAndScan(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(context.l10n.repairPhotoGallery),
                  ),
                ),
              ],
            ),
            if (_hint != null)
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
            const SizedBox(height: Insets.md),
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
