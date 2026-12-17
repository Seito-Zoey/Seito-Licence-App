import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../bloc/delivery_bloc.dart';
import '../domain/entities/delivery_info.dart';
import '../domain/repositories/delivery_repository.dart';
import '../../../shared/widgets/settings_menu_button.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/bottom_action_bar.dart';

/// P22-24 發送維修單：JPG 预览 + 时效 QR（倒计时/重签）+
/// WhatsApp/Email/系统分享。
class DeliveryPage extends StatelessWidget {
  const DeliveryPage({super.key, required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => DeliveryBloc(
        jobId: job.jobId,
        repository: context.read<DeliveryRepository>(),
      )..add(const DeliveryStarted()),
      child: _DeliveryView(job: job),
    );
  }
}

class _DeliveryView extends StatefulWidget {
  const _DeliveryView({required this.job});

  final Job job;

  @override
  State<_DeliveryView> createState() => _DeliveryViewState();
}

class _DeliveryViewState extends State<_DeliveryView> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // 倒计时每秒重绘；过期瞬间 view 自动重签。
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.dlvTitle),
        actions: const [SettingsMenuButton()],
      ),
      body: SafeArea(
        child: BlocBuilder<DeliveryBloc, DeliveryState>(
          builder: (context, state) {
            return switch (state) {
              DeliveryLoading() => const Center(
                child: CircularProgressIndicator.adaptive(),
              ),
              DeliveryReady(:final info) => _Ready(
                job: widget.job,
                info: info,
                remaining: info.qrExpiresAt.difference(DateTime.now()),
              ),
              DeliveryFailure(:final failure) => Center(
                child: Text(
                  context.messageForFailure(failure),
                  style: TextStyle(color: colors.textRegular, fontSize: 14),
                ),
              ),
            };
          },
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: BottomActionBar(
          child: OutlinedButton(
            onPressed: () => context.go('/'),
            child: Text(context.l10n.dlvBackHome),
          ),
        ),
      ),
    );
  }
}

class _Ready extends StatelessWidget {
  const _Ready({
    required this.job,
    required this.info,
    required this.remaining,
  });

  final Job job;
  final DeliveryInfo info;
  final Duration remaining;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final expired = remaining.isNegative;
    if (expired) {
      // 过期即重签（droppable 防重复触发）。
      context.read<DeliveryBloc>().add(const DeliveryQrRegenerateRequested());
    }
    return ListView(
      padding: const EdgeInsets.all(Insets.lg),
      children: [
        _SectionLabel(context.l10n.dlvSendThis),
        Card(
          child: InkWell(
            onTap: () =>
                SharePlus.instance.share(ShareParams(text: info.jpgUrl)),
            child: Padding(
              padding: const EdgeInsets.all(Insets.md),
              child: Row(
                children: [
                  Icon(Icons.image_outlined, color: colors.info, size: 28),
                  const SizedBox(width: Insets.md),
                  Expanded(
                    child: Text(
                      '${job.jobNo}.jpg',
                      style: TextStyle(color: colors.textPrimary, fontSize: 14),
                    ),
                  ),
                  Text(
                    context.l10n.dlvShareSheet,
                    style: TextStyle(color: colors.info, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: Insets.lg),
        _SectionLabel(context.l10n.dlvQrTitle),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.md),
            child: Column(
              children: [
                Center(
                  child: QrImageView(
                    data: info.qrPayload,
                    size: 180,
                    eyeStyle: QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: colors.textPrimary,
                    ),
                    dataModuleStyle: QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: Insets.sm),
                Text(
                  expired
                      ? context.l10n.dlvQrExpired
                      : context.l10n.dlvQrExpiresIn(
                          remaining.inMinutes,
                          '${remaining.inSeconds.remainder(60)}',
                        ),
                  style: TextStyle(
                    color: expired ? colors.danger : colors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                TextButton(
                  onPressed: () => context.read<DeliveryBloc>().add(
                    const DeliveryQrRegenerateRequested(),
                  ),
                  child: Text(context.l10n.dlvQrRegen),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Insets.lg),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _openWhatsApp(context),
                icon: const Icon(Icons.chat_outlined, size: 18),
                label: Text(context.l10n.dlvSendWhatsapp),
              ),
            ),
            const SizedBox(width: Insets.sm),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _openEmail(context),
                icon: const Icon(Icons.email_outlined, size: 18),
                label: Text(context.l10n.dlvSendEmail),
              ),
            ),
          ],
        ),
        if (info.pastSheets.isNotEmpty) ...[
          const SizedBox(height: Insets.lg),
          _SectionLabel(context.l10n.dlvPastSection),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Insets.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.dlvPastList,
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  for (final s in info.pastSheets)
                    InkWell(
                      onTap: () => SharePlus.instance.share(
                        ShareParams(text: s.jpgUrl),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: Insets.sm,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.image_outlined,
                              color: colors.info,
                              size: 20,
                            ),
                            const SizedBox(width: Insets.sm),
                            Expanded(
                              child: Text(
                                '${s.sheetNo}.jpg',
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.send_outlined,
                              color: colors.textSecondary,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    final phone = info.recipientPhone?.replaceAll('+', '') ?? '';
    final uri = Uri.parse(
      'https://wa.me/$phone?text=${Uri.encodeComponent(info.jpgUrl)}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openEmail(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: info.recipientEmail ?? '',
      queryParameters: {'subject': job.jobNo, 'body': info.jpgUrl},
    );
    await launchUrl(uri);
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.sm),
      child: Text(
        text,
        style: TextStyle(
          color: context.appColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
