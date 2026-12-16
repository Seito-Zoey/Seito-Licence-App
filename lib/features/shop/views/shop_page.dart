import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../bloc/shop_hardware_bloc.dart';
import '../domain/repositories/shop_repository.dart';
import '../widgets/hardware_card.dart';
import '../../../shared/widgets/settings_menu_button.dart';
import '../../../shared/widgets/bottom_action_bar.dart';
import '../../../shared/widgets/app_back_button.dart';

/// P07 店舖中枢页：硬件列表 + P08/P10/P11 入口。
/// 「開始維修」按钮预留给 P12 维修执行流。
class ShopPage extends StatelessWidget {
  const ShopPage({super.key, required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ShopHardwareBloc(
        shopRepository: context.read<ShopRepository>(),
        clientCode: job.clientCode ?? job.jobId,
      )..add(const ShopHardwareStarted()),
      child: _ShopView(job: job),
    );
  }
}

class _ShopView extends StatelessWidget {
  const _ShopView({required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(job.shopName),
        actions: const [SettingsMenuButton()],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 功能入口：SN 查询 / 零件搜索 / 維修記錄
            Padding(
              padding: const EdgeInsets.all(Insets.lg),
              child: Row(
                children: [
                  _EntryButton(
                    icon: Icons.qr_code_scanner,
                    label: context.l10n.shopSnTitle,
                    onTap: () => context.push('/job/${job.jobId}/shop/sn'),
                  ),
                  const SizedBox(width: Insets.sm),
                  _EntryButton(
                    icon: Icons.build_circle_outlined,
                    label: context.l10n.shopPartsTitle,
                    onTap: () => context.push('/job/${job.jobId}/shop/parts'),
                  ),
                  const SizedBox(width: Insets.sm),
                  _EntryButton(
                    icon: Icons.history,
                    label: context.l10n.shopRecordsTitle,
                    onTap: () => context.push(
                      '/job/${job.jobId}/shop/records',
                      extra: job,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: BlocBuilder<ShopHardwareBloc, ShopHardwareState>(
                builder: (context, state) => switch (state) {
                  ShopHardwareLoading() => const Center(
                    child: CircularProgressIndicator.adaptive(),
                  ),
                  ShopHardwareFailure(:final failure) => Center(
                    child: Text(
                      context.messageForFailure(failure),
                      style: TextStyle(color: colors.textRegular, fontSize: 14),
                    ),
                  ),
                  ShopHardwareReady(:final hardware) =>
                    hardware.isEmpty
                        ? Center(
                            child: Text(
                              context.l10n.shopHardwareEmpty,
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Insets.lg,
                            ),
                            itemCount: hardware.length,
                            itemBuilder: (context, i) => HardwareCard(
                              hardware: hardware[i],
                              onTap: () => context.push(
                                '/job/${job.jobId}/shop/sn',
                                extra: hardware[i].sn,
                              ),
                            ),
                          ),
                },
              ),
            ),
            BottomActionBar(
              child: FilledButton(
                onPressed: () =>
                    context.push('/job/${job.jobId}/repair', extra: job),
                child: Text(context.l10n.shopStartRepair),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryButton extends StatelessWidget {
  const _EntryButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          style: const TextStyle(fontSize: 12),
          overflow: TextOverflow.ellipsis,
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.info,
          padding: const EdgeInsets.symmetric(vertical: Insets.sm),
        ),
      ),
    );
  }
}
