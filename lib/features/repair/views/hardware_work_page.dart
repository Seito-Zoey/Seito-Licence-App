import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../shop/domain/entities/hardware.dart';
import '../../shop/domain/repositories/shop_repository.dart';
import '../bloc/repair_draft_bloc.dart';
import '../widgets/repair_labels.dart';
import '../bloc/repair_draft_event.dart';
import '../bloc/repair_draft_state.dart';
import '../domain/entities/draft_hardware.dart';
import '../domain/entities/draft_photo.dart';
import '../../../shared/widgets/header_actions.dart';
import '../../../shared/widgets/app_back_button.dart';

/// P15-19 单件硬件工作页：「相片 / 问题 / 借機記錄」3 tab +
/// 底部「取消維修 / 維修完成」。
class HardwareWorkPage extends StatelessWidget {
  const HardwareWorkPage({
    super.key,
    required this.jobId,
    required this.hardwareLocalId,
  });

  final String jobId;
  final String hardwareLocalId;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RepairDraftBloc, RepairDraftState>(
      listenWhen: (p, c) => c is RepairDraftReady && c.notice != null && p != c,
      listener: (context, state) {
        final notice = (state as RepairDraftReady).notice!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.messageForFailure(notice))),
        );
      },
      builder: (context, state) {
        final colors = context.appColors;
        final hw = switch (state) {
          RepairDraftReady(:final draft) =>
            draft.hardwares
                .where((h) => h.localId == hardwareLocalId)
                .firstOrNull,
          _ => null,
        };
        return Scaffold(
          appBar: AppBar(
            title: Text(hw?.name ?? context.l10n.repairTitle),
            leading: const AppBackButton(),
            actions: const [HeaderActions()],
          ),
          body: SafeArea(
            child: hw == null
                ? Center(
                    child: state is RepairDraftLoading
                        ? const CircularProgressIndicator.adaptive()
                        : Text(
                            '—',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                  )
                : _WorkBody(jobId: jobId, hardware: hw),
          ),
        );
      },
    );
  }
}

class _WorkBody extends StatelessWidget {
  const _WorkBody({required this.jobId, required this.hardware});

  final String jobId;
  final DraftHardware hardware;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: DefaultTabController(
            length: 3,
            child: Column(
              children: [
                TabBar(
                  tabs: [
                    Tab(text: context.l10n.repairTabPhotos),
                    Tab(text: context.l10n.repairTabProblem),
                    Tab(text: context.l10n.repairTabLends),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _PhotosTab(hardware: hardware),
                      _ProblemTab(hardware: hardware),
                      _LendsTab(jobId: jobId, hardware: hardware),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: hardware.finished
                      ? null
                      : () => _cancelRepair(context),
                  child: Text(context.l10n.repairCancelRepair),
                ),
              ),
              const SizedBox(width: Insets.sm),
              Expanded(
                child: FilledButton(
                  onPressed: hardware.finished
                      ? null
                      : () => context.read<RepairDraftBloc>().add(
                          RepairHardwareFinishRequested(hardware.localId),
                        ),
                  child: Text(context.l10n.repairFinish),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _cancelRepair(BuildContext context) async {
    final bloc = context.read<RepairDraftBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.repairCancelRepair),
        content: Text(dialogContext.l10n.repairPhotoDeleteMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.btnCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.l10n.btnConfirm),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      bloc.add(RepairHardwareRemoved(hardware.localId));
      if (context.mounted) context.pop();
    }
  }
}

// ── 相片 tab ─────────────────────────────────────────────
class _PhotosTab extends StatelessWidget {
  const _PhotosTab({required this.hardware});

  final DraftHardware hardware;

  static const _categories = PhotoCategory.values;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(Insets.lg),
      children: [
        for (final cat in _categories)
          _PhotoRow(hardware: hardware, category: cat),
      ],
    );
  }
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({required this.hardware, required this.category});

  final DraftHardware hardware;
  final PhotoCategory category;

  bool get _required =>
      category == PhotoCategory.machine || category == PhotoCategory.after;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final photos = hardware.photos[category] ?? const <DraftPhoto>[];
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                photoCategoryLabel(context, category),
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (_required)
                Text(
                  ' ${context.l10n.repairPhotoRequired}',
                  style: TextStyle(color: colors.danger, fontSize: 12),
                ),
            ],
          ),
          const SizedBox(height: Insets.sm),
          SizedBox(
            height: 72,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final p in photos)
                  Padding(
                    padding: const EdgeInsets.only(right: Insets.sm),
                    child: _PhotoThumb(
                      photo: p,
                      onLongPress: () => _confirmDelete(context, p),
                    ),
                  ),
                _AddPhotoTile(onTap: () => _pickPhoto(context, category)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickPhoto(BuildContext context, PhotoCategory category) async {
    final bloc = context.read<RepairDraftBloc>();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(sheetContext.l10n.repairPhotoCamera),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(sheetContext.l10n.repairPhotoGallery),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: Text(sheetContext.l10n.btnCancel),
              onTap: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1920,
      imageQuality: 80,
    );
    if (file == null) return;
    bloc.add(
      RepairPhotoAdded(
        hardwareLocalId: hardware.localId,
        category: category,
        localPath: file.path,
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, DraftPhoto photo) async {
    final bloc = context.read<RepairDraftBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.repairPhotoDeleteTitle),
        content: Text(dialogContext.l10n.repairPhotoDeleteMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.btnCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.l10n.btnConfirm),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      bloc.add(
        RepairPhotoRemoved(
          hardwareLocalId: hardware.localId,
          photoId: photo.photoId,
        ),
      );
    }
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.photo, required this.onLongPress});

  final DraftPhoto photo;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.sm),
        child: Image.file(
          File(photo.localPath),
          width: 72,
          height: 72,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.sm),
      onTap: onTap,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(Radii.sm),
        ),
        child: Icon(Icons.add, color: colors.textSecondary),
      ),
    );
  }
}

// ── 问题 tab（P17/P18：5 栏 + 記錄問題）────────────────────
class _ProblemTab extends StatefulWidget {
  const _ProblemTab({required this.hardware});

  final DraftHardware hardware;

  @override
  State<_ProblemTab> createState() => _ProblemTabState();
}

class _ProblemTabState extends State<_ProblemTab> {
  late final TextEditingController _problem;
  late final TextEditingController _problemSet;
  late final TextEditingController _problemCause;
  late final TextEditingController _solution;
  late final TextEditingController _remark;

  @override
  void initState() {
    super.initState();
    final hw = widget.hardware;
    _problem = TextEditingController(text: hw.problem);
    _problemSet = TextEditingController(text: hw.problemSet);
    _problemCause = TextEditingController(text: hw.problemCause);
    _solution = TextEditingController(text: hw.solution);
    _remark = TextEditingController(text: hw.remark);
  }

  @override
  void dispose() {
    for (final c in [
      _problem,
      _problemSet,
      _problemCause,
      _solution,
      _remark,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fields = <(String, TextEditingController)>[
      (context.l10n.shopRecordFieldProblem, _problem),
      (context.l10n.shopRecordFieldProblemSet, _problemSet),
      (context.l10n.shopRecordFieldProblemCause, _problemCause),
      (context.l10n.shopRecordFieldSolution, _solution),
      (context.l10n.shopRecordFieldRemark, _remark),
    ];
    return ListView(
      padding: const EdgeInsets.all(Insets.lg),
      children: [
        for (final (label, ctrl) in fields)
          Padding(
            padding: const EdgeInsets.only(bottom: Insets.md),
            child: TextField(
              controller: ctrl,
              decoration: InputDecoration(labelText: label, isDense: true),
              maxLines: null,
            ),
          ),
        FilledButton(
          onPressed: () {
            context.read<RepairDraftBloc>().add(
              RepairProblemSaved(
                hardwareLocalId: widget.hardware.localId,
                problem: _problem.text,
                problemSet: _problemSet.text,
                problemCause: _problemCause.text,
                solution: _solution.text,
                remark: _remark.text,
              ),
            );
            FocusScope.of(context).unfocus();
          },
          child: Text(context.l10n.repairProblemSave),
        ),
      ],
    );
  }
}

// ── 借機記錄 tab（P19：借机列表 + Seito 专用按钮 + 選擇零件）──
class _LendsTab extends StatelessWidget {
  const _LendsTab({required this.jobId, required this.hardware});

  final String jobId;
  final DraftHardware hardware;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isSeito = hardware.ownership == HardwareOwnership.seito;
    return ListView(
      padding: const EdgeInsets.all(Insets.lg),
      children: [
        Wrap(
          spacing: Insets.sm,
          runSpacing: Insets.xs,
          children: [
            OutlinedButton(
              onPressed: () => _addLend(context),
              child: Text(context.l10n.repairLendAdd),
            ),
            if (isSeito) ...[
              OutlinedButton(
                onPressed: () => _addLend(context),
                child: Text(context.l10n.repairLendReplace),
              ),
              OutlinedButton(
                onPressed: hardware.lends.any((l) => !l.isReturned)
                    ? () => _returnLend(context)
                    : null,
                child: Text(context.l10n.repairLendTakeBack),
              ),
            ],
          ],
        ),
        const SizedBox(height: Insets.lg),
        if (hardware.lends.isEmpty)
          Text(
            context.l10n.repairLendEmpty,
            style: TextStyle(color: colors.textSecondary, fontSize: 13),
          )
        else
          for (final l in hardware.lends)
            Card(
              margin: const EdgeInsets.symmetric(vertical: Insets.xs),
              child: ListTile(
                title: Text(
                  '${context.l10n.repairLendLentAt}: '
                  '${_fmt(l.lentAt)}',
                  style: TextStyle(color: colors.textPrimary, fontSize: 13),
                ),
                subtitle: Text(
                  '${context.l10n.repairLendExpectedReturn}: '
                  '${_fmt(l.expectedReturnAt)}',
                  style: TextStyle(color: colors.textSecondary, fontSize: 12),
                ),
                trailing: Text(
                  context.l10n.repairLendReturned,
                  style: TextStyle(
                    color: l.isReturned ? colors.textSecondary : colors.info,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        const Divider(height: Insets.xl),
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.repairPartsSelected,
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => _pickPart(context),
              icon: const Icon(Icons.add, size: 16),
              label: Text(context.l10n.repairPartsAdd),
            ),
          ],
        ),
        for (final p in hardware.parts)
          Card(
            margin: const EdgeInsets.symmetric(vertical: Insets.xs),
            child: ListTile(
              dense: true,
              title: Text(
                '${p.partNo} ${p.nameZh} / ${p.nameEn}',
                style: TextStyle(color: colors.textPrimary, fontSize: 13),
              ),
              subtitle: Text(
                context.l10n.repairPartsQty('${p.qty}'),
                style: TextStyle(color: colors.textSecondary, fontSize: 12),
              ),
              trailing: TextButton(
                onPressed: () => context.read<RepairDraftBloc>().add(
                  RepairPartRemoved(
                    hardwareLocalId: hardware.localId,
                    partNo: p.partNo,
                  ),
                ),
                child: Text(
                  context.l10n.repairPartsRemove,
                  style: TextStyle(color: colors.danger, fontSize: 12),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> _addLend(BuildContext context) async {
    final bloc = context.read<RepairDraftBloc>();
    final snCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.repairLendAdd),
        content: TextField(
          controller: snCtrl,
          decoration: InputDecoration(
            labelText: dialogContext.l10n.repairAddHwSn,
            isDense: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.btnCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.l10n.btnConfirm),
          ),
        ],
      ),
    );
    if ((confirmed ?? false) && snCtrl.text.trim().isNotEmpty) {
      final now = DateTime.now();
      bloc.add(
        RepairLendAdded(
          hardwareLocalId: hardware.localId,
          lend: LendRecord(
            lendId: 'lend-${now.microsecondsSinceEpoch}',
            lentAt: now,
            expectedReturnAt: now.add(const Duration(days: 7)),
            note: snCtrl.text.trim(),
          ),
        ),
      );
    }
  }

  void _returnLend(BuildContext context) {
    final open = hardware.lends.where((l) => !l.isReturned).firstOrNull;
    if (open == null) return;
    context.read<RepairDraftBloc>().add(
      RepairLendReturned(
        hardwareLocalId: hardware.localId,
        lendId: open.lendId,
      ),
    );
  }

  Future<void> _pickPart(BuildContext context) async {
    final bloc = context.read<RepairDraftBloc>();
    final repo = context.read<ShopRepository>();
    final parts = await repo.searchParts('');
    if (!context.mounted) return;
    final part = await showModalBottomSheet<SelectedPart>(
      context: context,
      builder: (sheetContext) {
        final colors = sheetContext.appColors;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.all(Insets.lg),
                child: Text(
                  sheetContext.l10n.repairPartsPickTitle,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              for (final p in parts)
                ListTile(
                  title: Text('${p.partNo} ${p.nameZh} / ${p.nameEn}'),
                  onTap: () => Navigator.of(sheetContext).pop(
                    SelectedPart(
                      partNo: p.partNo,
                      nameZh: p.nameZh,
                      nameEn: p.nameEn,
                      qty: 1,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
    if (part != null) {
      bloc.add(RepairPartAdded(hardwareLocalId: hardware.localId, part: part));
    }
  }
}
