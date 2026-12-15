import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../bloc/sn_search_bloc.dart';
import '../domain/repositories/shop_repository.dart';
import '../widgets/record_tile.dart';
import '../../../shared/widgets/header_actions.dart';
import '../../../shared/widgets/app_back_button.dart';

/// P08：相机扫码或手动输 SN → 最近 5 条维修记录。
/// `initialSn`：从 P07 硬件卡片点入时预填该设备 SN。
class SnSearchPage extends StatelessWidget {
  const SnSearchPage({super.key, this.jobId, this.initialSn});

  final String? jobId;
  final String? initialSn;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          SnSearchBloc(shopRepository: context.read<ShopRepository>()),
      child: _SnSearchView(jobId: jobId, initialSn: initialSn),
    );
  }
}

class _SnSearchView extends StatefulWidget {
  const _SnSearchView({this.jobId, this.initialSn});

  final String? jobId;
  final String? initialSn;

  @override
  State<_SnSearchView> createState() => _SnSearchViewState();
}

class _SnSearchViewState extends State<_SnSearchView> {
  final _controller = TextEditingController();
  bool _scanned = false;

  @override
  void initState() {
    super.initState();
    final sn = widget.initialSn;
    if (sn != null) {
      _controller.text = sn;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<SnSearchBloc>().add(SnSearchSubmitted(sn));
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.shopSnTitle),
        actions: const [HeaderActions()],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 扫码区（mobile_scanner 已限流；防重复提交靠 _scanned 标记）
            SizedBox(
              height: 200,
              child: ClipRect(
                child: MobileScanner(
                  onDetect: (capture) {
                    if (_scanned) return;
                    final code = capture.barcodes.firstOrNull?.rawValue;
                    if (code == null || code.isEmpty) return;
                    _scanned = true;
                    _controller.text = code;
                    context.read<SnSearchBloc>().add(SnSearchSubmitted(code));
                    // 2s 后恢复扫码，便于继续扫下一台
                    Future.delayed(const Duration(seconds: 2), () {
                      if (mounted) setState(() => _scanned = false);
                    });
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Insets.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.shopSnHint,
                    style: TextStyle(color: colors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: Insets.sm),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          decoration: InputDecoration(
                            hintText: context.l10n.shopSnInputHint,
                            isDense: true,
                          ),
                          onSubmitted: _submit,
                        ),
                      ),
                      const SizedBox(width: Insets.sm),
                      FilledButton(
                        onPressed: () => _submit(_controller.text),
                        child: Text(context.l10n.btnConfirm),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: BlocBuilder<SnSearchBloc, SnSearchState>(
                builder: (context, state) => switch (state) {
                  SnSearchIdle() => const SizedBox.shrink(),
                  SnSearchInProgress() => const Center(
                    child: CircularProgressIndicator.adaptive(),
                  ),
                  SnSearchNotFound() => Center(
                    child: Text(
                      context.l10n.shopSnNotFound,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  SnSearchFailure(:final failure) => Center(
                    child: Text(
                      context.messageForFailure(failure),
                      style: TextStyle(color: colors.textRegular, fontSize: 14),
                    ),
                  ),
                  SnSearchSuccess(:final records) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Insets.lg,
                        ),
                        child: Text(
                          context.l10n.shopSnResults,
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Insets.lg,
                            vertical: Insets.sm,
                          ),
                          itemCount: records.length,
                          itemBuilder: (context, i) => RecordTile(
                            record: records[i],
                            onTap: () => context.push(
                              '/job/${widget.jobId}/shop/record/${records[i].recordId}',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submit(String sn) =>
      context.read<SnSearchBloc>().add(SnSearchSubmitted(sn));
}
