import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../shared/widgets/failure_snack_bar.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_palette.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../shop/domain/entities/hardware.dart';
import '../../shop/domain/entities/part.dart';
import '../../shop/domain/repositories/shop_repository.dart';
import '../bloc/repair_draft_bloc.dart';
import '../widgets/repair_labels.dart';
import '../bloc/repair_draft_event.dart';
import '../bloc/repair_draft_state.dart';
import '../domain/entities/draft_hardware.dart';
import '../domain/entities/draft_photo.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../../../shared/widgets/settings_menu_button.dart';
import '../../../shared/widgets/confirm_dialog_actions.dart';
import '../../../shared/widgets/dashed_border_card.dart';
import '../../../shared/widgets/underline_text_field.dart';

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
        showFailureSnackBar(context, notice);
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
          appBar: CommonAppBar(
            title: context.l10n.repairHwWorkTitle,
            actions: [
              // PRD P15：標題右側「< 上一頁」返回键
              TextButton(
                onPressed: () => context.pop(),
                child: Text(context.l10n.repairPrevPage),
              ),
              const SettingsMenuButton(),
            ],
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
                    Tab(text: context.l10n.repairTabLendOrParts),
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
                      : () => _finishRepair(context),
                  child: Text(context.l10n.repairFinish),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 維修完成 → 返回已維修硬件清單（P12）。
  /// 必填相片不齐时 Bloc emit notice（snack 由上层 BlocConsumer 弹），不跳走。
  Future<void> _finishRepair(BuildContext context) async {
    final bloc = context.read<RepairDraftBloc>();
    bloc.add(RepairHardwareFinishRequested(hardware.localId));
    // 等该事件处理产出的首个 Ready：finished=true → 返回清单
    final next = await bloc.stream
        .firstWhere((s) => s is RepairDraftReady)
        .timeout(const Duration(seconds: 5), onTimeout: () => bloc.state);
    if (!context.mounted || next is! RepairDraftReady) return;
    final finished = next.draft.hardwares.any(
      (h) => h.localId == hardware.localId && h.finished,
    );
    if (finished) context.pop();
  }

  Future<void> _cancelRepair(BuildContext context) async {
    final bloc = context.read<RepairDraftBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.repairCancelRepair),
        content: Text(dialogContext.l10n.repairCancelRepairMessage),
        actionsPadding: EdgeInsets.zero,
        actions: const [ConfirmDialogActions()],
      ),
    );
    if (confirmed ?? false) {
      bloc.add(RepairHardwareRemoved(hardware.localId));
      if (context.mounted) context.pop();
    }
  }
}

// ── 相片 tab（P15-17：4 张独立卡片；備註卡附文字備註）───────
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
          _PhotoCard(hardware: hardware, category: cat),
      ],
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({required this.hardware, required this.category});

  final DraftHardware hardware;
  final PhotoCategory category;

  bool get _required =>
      category == PhotoCategory.machine || category == PhotoCategory.after;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final photos = hardware.photos[category] ?? const <DraftPhoto>[];
    return Card(
      margin: const EdgeInsets.only(bottom: Insets.lg),
      child: Padding(
        padding: const EdgeInsets.all(Insets.md),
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
              height: 92,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < photos.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: Insets.sm),
                      child: _PhotoThumb(
                        photo: photos[i],
                        index: i + 1,
                        onDelete: () => _confirmDelete(context, photos[i]),
                      ),
                    ),
                  _AddPhotoTile(onTap: () => _pickPhoto(context, category)),
                ],
              ),
            ),
            if (category == PhotoCategory.note) _NoteEditor(hardware: hardware),
          ],
        ),
      ),
    );
  }

  /// P16：点「+」弹「新增相片」模态窗（只支援相片提示 +
  /// 開相機拍照 / 從相簿選取 / 取消 三键）。
  Future<void> _pickPhoto(BuildContext context, PhotoCategory category) async {
    final bloc = context.read<RepairDraftBloc>();
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.repairPhotoAddTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dialogContext.l10n.repairPhotoOnlyHint,
              style: TextStyle(
                color: dialogContext.appColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: Insets.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () =>
                    Navigator.of(dialogContext).pop(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: Text(dialogContext.l10n.repairPhotoCamera),
              ),
            ),
            const SizedBox(height: Insets.xs),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () =>
                    Navigator.of(dialogContext).pop(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: Text(dialogContext.l10n.repairPhotoGallery),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.l10n.btnCancel),
          ),
        ],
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

  /// P16：长按缩图 →「確定刪除此相片？」确认窗。
  Future<void> _confirmDelete(BuildContext context, DraftPhoto photo) async {
    final bloc = context.read<RepairDraftBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.repairPhotoDeleteTitle),
        content: Text(dialogContext.l10n.repairPhotoDeleteMessage),
        actionsPadding: EdgeInsets.zero,
        actions: [
          ConfirmDialogActions(
            confirmLabel: dialogContext.l10n.repairPhotoDeleteConfirm,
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

/// P17：備註卡内的文字備註 + 「儲存備註」。
class _NoteEditor extends StatefulWidget {
  const _NoteEditor({required this.hardware});

  final DraftHardware hardware;

  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.hardware.note);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: Insets.sm),
        TextField(
          controller: _ctrl,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: context.l10n.repairNoteText,
            isDense: true,
          ),
        ),
        const SizedBox(height: Insets.sm),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.tonal(
            onPressed: () {
              context.read<RepairDraftBloc>().add(
                RepairNoteSaved(
                  hardwareLocalId: widget.hardware.localId,
                  note: _ctrl.text,
                ),
              );
              FocusScope.of(context).unfocus();
            },
            child: Text(context.l10n.repairNoteSave),
          ),
        ),
      ],
    );
  }
}

/// PRD P15-16：缩图带编号 1,2...；长按弹删除确认（PRD），
/// 右上角 × 徽标直达同一确认窗——长按不可发现。
class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({
    required this.photo,
    required this.index,
    required this.onDelete,
  });

  final DraftPhoto photo;
  final int index;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return GestureDetector(
      onLongPress: onDelete,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(Radii.sm),
                child: Image.file(
                  File(photo.localPath),
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                top: 2,
                right: 2,
                // 徽标视觉 18px，Padding 扩触控区到 32（<44dp 指引的下限妥协，
                // 再大就遮到缩图主体）；opaque 让空白区也可点
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onDelete,
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: colors.danger,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 12,
                        color: AppPalette.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '$index',
            style: TextStyle(color: colors.textSecondary, fontSize: 11),
          ),
        ],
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
          child: Text(context.l10n.repairSave),
        ),
      ],
    );
  }
}

// ── 借機或零件 tab（P19：三操作按钮 + 借機記錄 + 已選零件）──
class _LendsTab extends StatelessWidget {
  const _LendsTab({required this.jobId, required this.hardware});

  final String jobId;
  final DraftHardware hardware;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isSeito = hardware.ownership == HardwareOwnership.seito;
    final hasOpenLend = hardware.lends.any((l) => !l.isReturned);
    return ListView(
      padding: const EdgeInsets.all(Insets.lg),
      children: [
        // P19 三操作按钮：增加零件 / 增加借機（Seito→替換另一台借機）/ 收回客人機器
        Wrap(
          spacing: Insets.sm,
          runSpacing: Insets.xs,
          children: [
            OutlinedButton(
              onPressed: () => _pickPart(context),
              child: Text(context.l10n.repairPartsAdd),
            ),
            OutlinedButton(
              onPressed: () => _addLend(context),
              child: Text(
                isSeito
                    ? context.l10n.repairLendReplace
                    : context.l10n.repairLendAdd,
              ),
            ),
            OutlinedButton(
              onPressed: hasOpenLend ? () => _returnLend(context) : null,
              child: Text(context.l10n.repairLendTakeBack),
            ),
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
              margin: const EdgeInsets.only(bottom: Insets.xs),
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
                  l.isReturned
                      ? context.l10n.repairLendReturned
                      : context.l10n.repairLendLending,
                  style: TextStyle(
                    color: l.isReturned ? colors.textSecondary : colors.info,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        const Divider(height: Insets.lg),
        Text(
          context.l10n.repairPartsSelected,
          style: TextStyle(
            color: colors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: Insets.sm),
        for (final p in hardware.parts)
          Card(
            margin: const EdgeInsets.only(bottom: Insets.xs),
            child: ListTile(
              dense: true,
              title: Text(
                '${p.partNo} ${p.nameZh} / ${p.nameEn} × ${p.qty}',
                style: TextStyle(color: colors.textPrimary, fontSize: 13),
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
        const SizedBox(height: Insets.sm),
        // P19：「+ 加其他零件」虛線卡片
        DashedBorderCard(
          borderColor: colors.textSecondary,
          height: 44,
          onTap: () => _pickPart(context),
          child: Text(
            context.l10n.repairPartsAddOther,
            style: TextStyle(color: colors.textRegular, fontSize: 13),
          ),
        ),
        const SizedBox(height: Insets.lg),
        // P19：「儲存」返回已維修硬件清單
        FilledButton(
          onPressed: () => context.pop(),
          child: Text(context.l10n.repairSave),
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
        actionsPadding: EdgeInsets.zero,
        actions: const [ConfirmDialogActions()],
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
    final part = await showModalBottomSheet<SelectedPart>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _PartPickerSheet(repo: repo),
    );
    if (part != null) {
      bloc.add(RepairPartAdded(hardwareLocalId: hardware.localId, part: part));
    }
  }
}

/// 選擇零件彈層：搜尋框 + 300ms 防抖走伺服器 `searchParts(kw)`
/// （kw 命中零件編號/中文、英文名）——零件多時不再全量長滾動。
class _PartPickerSheet extends StatefulWidget {
  const _PartPickerSheet({required this.repo});

  final ShopRepository repo;

  @override
  State<_PartPickerSheet> createState() => _PartPickerSheetState();
}

class _PartPickerSheetState extends State<_PartPickerSheet> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  List<Part>? _parts;
  bool _loading = false;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => _search(q.trim()),
    );
  }

  Future<void> _search(String q) async {
    final seq = ++_seq;
    setState(() => _loading = true);
    List<Part> parts;
    try {
      parts = await widget.repo.searchParts(q);
    } on Object {
      parts = const [];
    }
    if (seq != _seq || !mounted) return;
    setState(() {
      _parts = parts;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final parts = _parts;
    return Padding(
      // 鍵盤彈起時讓出底部空間
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(Insets.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.repairPartsPickTitle,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: Insets.sm),
                    // 公共输入框：图标与文字垂直居中对齐（同 P10 搜索页）
                    UnderlineTextField(
                      icon: Icons.search,
                      controller: _ctrl,
                      autofocus: true,
                      hintText: context.l10n.shopPartsHint,
                      onChanged: _onChanged,
                    ),
                  ],
                ),
              ),
              if (_loading) const LinearProgressIndicator(minHeight: 2),
              Expanded(
                child: parts == null
                    ? const Center(child: CircularProgressIndicator())
                    : parts.isEmpty
                    ? Center(
                        child: Text(
                          context.l10n.shopPartsEmpty,
                          style: TextStyle(color: colors.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        itemCount: parts.length,
                        itemBuilder: (context, i) {
                          final p = parts[i];
                          return ListTile(
                            title: Text(
                              '${p.partNo} ${p.nameZh} / ${p.nameEn}',
                            ),
                            onTap: () => Navigator.of(context).pop(
                              SelectedPart(
                                partNo: p.partNo,
                                nameZh: p.nameZh,
                                nameEn: p.nameEn,
                                qty: 1,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
