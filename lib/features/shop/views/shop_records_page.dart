import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../bloc/shop_records_bloc.dart';
import '../domain/entities/repair_record.dart';
import '../domain/repositories/shop_repository.dart';
import '../widgets/record_tile.dart';
import '../../../shared/widgets/settings_menu_button.dart';
import '../../../shared/widgets/app_back_button.dart';

/// P11：店舖最近 10 条记录，顶部「維修(SR)/裝機(RM)」tab。
class ShopRecordsPage extends StatelessWidget {
  const ShopRecordsPage({
    super.key,
    required this.clientCode,
    required this.jobId,
  });

  final String clientCode;
  final String? jobId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ShopRecordsBloc(
        shopRepository: context.read<ShopRepository>(),
        clientCode: clientCode,
      )..add(const ShopRecordsStarted()),
      child: _ShopRecordsView(jobId: jobId),
    );
  }
}

class _ShopRecordsView extends StatelessWidget {
  const _ShopRecordsView({this.jobId});

  final String? jobId;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.shopRecordsTitle),
        actions: const [SettingsMenuButton()],
      ),
      body: SafeArea(
        child: BlocBuilder<ShopRecordsBloc, ShopRecordsState>(
          builder: (context, state) => switch (state) {
            ShopRecordsLoading() => const Center(
              child: CircularProgressIndicator.adaptive(),
            ),
            ShopRecordsFailure(:final failure) => Center(
              child: Text(
                context.messageForFailure(failure),
                style: TextStyle(color: colors.textRegular, fontSize: 14),
              ),
            ),
            ShopRecordsReady(:final records, :final activeTab) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(Insets.lg),
                  child: SegmentedButton<RecordType>(
                    segments: [
                      ButtonSegment(
                        value: RecordType.repair,
                        label: Text(context.l10n.shopRecordsTabRepair),
                      ),
                      ButtonSegment(
                        value: RecordType.install,
                        label: Text(context.l10n.shopRecordsTabInstall),
                      ),
                    ],
                    selected: {activeTab},
                    onSelectionChanged: (sel) => context
                        .read<ShopRecordsBloc>()
                        .add(ShopRecordsTabChanged(sel.first)),
                  ),
                ),
                Expanded(
                  child: records.isEmpty
                      ? Center(
                          child: Text(
                            context.l10n.shopRecordsEmpty,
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
                          itemCount: records.length,
                          itemBuilder: (context, i) => RecordTile(
                            record: records[i],
                            onTap: () => context.push(
                              '/job/$jobId/shop/record/${records[i].recordId}',
                            ),
                          ),
                        ),
                ),
              ],
            ),
          },
        ),
      ),
    );
  }
}
