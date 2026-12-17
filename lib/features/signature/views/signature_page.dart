import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:signature/signature.dart';

import '../../../shared/widgets/failure_snack_bar.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../arrival/bloc/geofence_cubit.dart';
import '../../arrival/bloc/geofence_state.dart';
import '../../arrival/domain/repositories/position_source.dart';
import '../../repair/bloc/repair_draft_bloc.dart';
import '../../repair/bloc/repair_draft_event.dart';
import '../../repair/bloc/repair_draft_state.dart';
import '../../repair/domain/repositories/draft_store.dart';
import '../../shop/domain/repositories/completed_records_store.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../today_jobs/domain/repositories/jobs_repository.dart';
import '../bloc/submit_bloc.dart';
import '../../../shared/widgets/settings_menu_button.dart';
import '../../../shared/widgets/bottom_action_bar.dart';
import '../../../shared/widgets/app_back_button.dart';

/// P21 客戶簽署：姓名/岗位 + 签名画板 + 100m 围栏复核 → 提交。
class SignaturePage extends StatelessWidget {
  const SignaturePage({super.key, required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => SubmitBloc(
            job: job,
            jobsRepository: context.read<JobsRepository>(),
            draftStore: context.read<DraftStore>(),
            recordsStore: context.read<CompletedRecordsStore>(),
          ),
        ),
        if (job.shopLat != null && job.shopLng != null)
          BlocProvider(
            create: (context) => GeofenceCubit(
              positionSource: context.read<PositionSource>(),
              targetLat: job.shopLat!,
              targetLng: job.shopLng!,
            ),
          ),
      ],
      child: _SignatureView(job: job),
    );
  }
}

class _SignatureView extends StatefulWidget {
  const _SignatureView({required this.job});

  final Job job;

  @override
  State<_SignatureView> createState() => _SignatureViewState();
}

class _SignatureViewState extends State<_SignatureView> {
  late final SignatureController _pad;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _roleCtrl;

  @override
  void initState() {
    super.initState();
    _pad = SignatureController(penStrokeWidth: 3, exportBackgroundColor: null);
    _nameCtrl = TextEditingController();
    _roleCtrl = TextEditingController();
    // 预填草稿里 P12 已录入的姓名/岗位。
    final state = context.read<RepairDraftBloc>().state;
    if (state is RepairDraftReady) {
      _nameCtrl.text = state.draft.signeeName ?? '';
      _roleCtrl.text = state.draft.signeeRole ?? '';
    }
    _pad.addListener(() => setState(() {}));
    _nameCtrl.addListener(() => setState(() {}));
    _roleCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _pad.dispose();
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    super.dispose();
  }

  // PRD P21：三個必填 —— 負責人姓名 / 崗位 / 簽署
  bool get _formOk =>
      _nameCtrl.text.trim().isNotEmpty &&
      _roleCtrl.text.trim().isNotEmpty &&
      _pad.isNotEmpty;

  Future<void> _submit() async {
    final submitBloc = context.read<SubmitBloc>();
    final draftBloc = context.read<RepairDraftBloc>();
    // 签名 PNG 导出 → 落临时文件 → 路径回写草稿（随单上传前的事实源）。
    final bytes = await _pad.toPngBytes();
    if (bytes == null) return;
    final dir = Directory.systemTemp;
    final file = File(
      '${dir.path}/sig_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(bytes);
    draftBloc.add(
      RepairSigneeChanged(
        name: _nameCtrl.text.trim(),
        role: _roleCtrl.text.trim(),
        signaturePath: file.path,
      ),
    );
    submitBloc.add(SubmitRequested(signaturePath: file.path));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return BlocListener<SubmitBloc, SubmitState>(
      listener: (context, state) async {
        if (state is SubmitSuccess) {
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) => AlertDialog(
              title: Text(dialogContext.l10n.signDoneTitle),
              content: Text(dialogContext.l10n.signDoneMessage),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(dialogContext.l10n.btnConfirm),
                ),
              ],
            ),
          );
          // PRD 6.3：提交簽署後返回今日 Call 主頁（已完成卡片 → 發送維修單）
          if (context.mounted) context.go('/');
        } else if (state is SubmitFailed) {
          showFailureSnackBar(context, state.failure);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(context.l10n.signTitle),
          actions: const [SettingsMenuButton()],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(Insets.lg),
                  children: [
                    TextField(
                      controller: _nameCtrl,
                      decoration: InputDecoration(
                        labelText: context.l10n.signName,
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: Insets.md),
                    TextField(
                      controller: _roleCtrl,
                      decoration: InputDecoration(
                        labelText: context.l10n.signRole,
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: Insets.lg),
                    Container(
                      height: 220,
                      decoration: BoxDecoration(
                        color: colors.surface,
                        border: Border.all(color: colors.border),
                        borderRadius: BorderRadius.circular(Radii.md),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          Signature(
                            controller: _pad,
                            backgroundColor: colors.surface,
                          ),
                          if (_pad.isEmpty)
                            Center(
                              child: Text(
                                context.l10n.signPadHint,
                                style: TextStyle(
                                  color: colors.textPlaceholder,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const _GeofenceHint(),
                  ],
                ),
              ),
              BottomActionBar(
                child: BlocBuilder<SubmitBloc, SubmitState>(
                  builder: (context, submitState) {
                    final withinFence =
                        context.watch<GeofenceCubit?>()?.state
                            is GeofenceLocated
                        ? (context.read<GeofenceCubit>().state
                                  as GeofenceLocated)
                              .withinFence
                        : true; // 无坐标时不做围栏（fake 数据兜底）
                    return Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed:
                                _pad.isEmpty ? null : () => _pad.clear(),
                            child: Text(context.l10n.signClear),
                          ),
                        ),
                        const SizedBox(width: Insets.sm),
                        Expanded(
                          child: FilledButton(
                            onPressed:
                                _formOk &&
                                    withinFence &&
                                    submitState is! SubmitInFlight
                                ? _submit
                                : null,
                            child: submitState is SubmitInFlight
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator
                                        .adaptive(strokeWidth: 2),
                                  )
                                : Text(context.l10n.signSubmit),
                          ),
                        ),
                      ],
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

class _GeofenceHint extends StatelessWidget {
  const _GeofenceHint();

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<GeofenceCubit?>();
    if (cubit == null) return const SizedBox.shrink();
    final colors = context.appColors;
    return BlocBuilder<GeofenceCubit, GeofenceState>(
      builder: (context, state) {
        final (text, color) = switch (state) {
          GeofenceLocating() => (
            context.l10n.signLocating,
            colors.textSecondary,
          ),
          GeofenceUnavailable() => (
            context.l10n.signLocating,
            colors.textSecondary,
          ),
          GeofenceLocated(:final distanceM, :final withinFence)
              when withinFence =>
            (context.l10n.jobDistanceM(distanceM.round()), colors.success),
          GeofenceLocated() => (
            context.l10n.signOutOfRange,
            colors.danger,
          ),
        };
        return Padding(
          padding: const EdgeInsets.only(top: Insets.xs),
          child: Row(
            children: [
              Icon(
                state is GeofenceLocated && state.withinFence
                    ? Icons.location_on
                    : Icons.location_searching,
                size: 14,
                color: color,
              ),
              const SizedBox(width: 4),
              Text(text, style: TextStyle(color: color, fontSize: 12)),
              if (kDebugMode &&
                  !(state is GeofenceLocated && state.withinFence))
                TextButton(
                  onPressed: cubit.debugSimulate,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.only(left: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('模擬到店 (debug)'),
                ),
            ],
          ),
        );
      },
    );
  }
}
