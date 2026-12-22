import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/settings_menu_button.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/underline_text_field.dart';
import '../bloc/parts_search_bloc.dart';
import '../domain/entities/hardware.dart';
import '../domain/entities/part.dart';
import '../domain/repositories/shop_repository.dart';
import '../widgets/hardware_context_line.dart';

/// P10：零件搜索——中英文名模糊匹配，结果按最少存量升序。
/// `hardware` 非空 → 该型号合用零件（P07 硬件卡「合用零件」入口）：
/// 变列表页形态（无搜索栏，页首展示名称+型号+SN）。
class PartsSearchPage extends StatelessWidget {
  const PartsSearchPage({super.key, this.hardware});

  final ShopHardware? hardware;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => PartsSearchBloc(
        shopRepository: context.read<ShopRepository>(),
        modelCode: hardware?.modelNo,
      )..add(const PartsSearchStarted()),
      child: _PartsSearchView(hardware: hardware),
    );
  }
}

class _PartsSearchView extends StatefulWidget {
  const _PartsSearchView({this.hardware});

  final ShopHardware? hardware;

  @override
  State<_PartsSearchView> createState() => _PartsSearchViewState();
}

class _PartsSearchViewState extends State<_PartsSearchView> {
  static const _pageSize = 20;

  int _visible = _pageSize;

  List<Part> _shown(List<Part> parts) =>
      parts.take(_visible).toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        // 硬件卡「合用零件」进入 = 列表语义；零件入口进入 = 搜索语义
        title: Text(
          widget.hardware == null
              ? context.l10n.shopPartsTitle
              : context.l10n.shopPartsCompatible,
        ),
        actions: const [SettingsMenuButton()],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Insets.lg,
                vertical: Insets.md,
              ),
              // 硬件卡进入：硬件是上下文不是搜索条件——只读展示，
              // 隐藏搜索栏（同 P08 记录模式的处理）
              child: widget.hardware == null
                  ? UnderlineTextField(
                      icon: Icons.search,
                      autofocus: true,
                      hintText: context.l10n.shopPartsHint,
                      onChanged: (q) => context.read<PartsSearchBloc>().add(
                        PartsQueryChanged(q),
                      ),
                    )
                  : HardwareContextLine(hardware: widget.hardware!),
            ),
            Expanded(
              // 新一批搜索结果（parts 实例变了）→ 重置分页
              child: BlocConsumer<PartsSearchBloc, PartsSearchState>(
                listenWhen: (p, c) =>
                    c is PartsSearchSuccess &&
                    (p is! PartsSearchSuccess || !identical(p.parts, c.parts)),
                listener: (context, state) =>
                    setState(() => _visible = _pageSize),
                builder: (context, state) => switch (state) {
                  PartsSearchIdle() => const SizedBox.shrink(),
                  PartsSearchInProgress() => const Center(
                    child: CircularProgressIndicator.adaptive(),
                  ),
                  PartsSearchFailure(:final failure) => Center(
                    child: Text(
                      context.messageForFailure(failure),
                      style: TextStyle(color: colors.textRegular, fontSize: 14),
                    ),
                  ),
                  PartsSearchSuccess(:final parts) =>
                    parts.isEmpty
                        ? Center(
                            child: Text(
                              context.l10n.shopPartsEmpty,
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
                            itemCount:
                                _shown(parts).length +
                                (_shown(parts).length < parts.length ? 1 : 0),
                            itemBuilder: (context, i) {
                              if (i >= _shown(parts).length) {
                                return Center(
                                  child: TextButton(
                                    onPressed: () =>
                                        setState(() => _visible += _pageSize),
                                    child: Text(context.l10n.shopPartsLoadMore),
                                  ),
                                );
                              }
                              final p = _shown(parts)[i];
                              return Card(
                                margin: const EdgeInsets.symmetric(
                                  vertical: Insets.xs,
                                ),
                                child: ListTile(
                                  title: Text(
                                    '${p.nameZh} / ${p.nameEn}',
                                    style: TextStyle(
                                      color: colors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${p.partNo} · '
                                    '${context.l10n.shopPartsMinStock('${p.minStock}')}',
                                    style: TextStyle(
                                      color: colors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  trailing: Text(
                                    context.l10n.shopPartsPrice(
                                      NumberFormat('#,##0').format(p.price),
                                    ),
                                    style: TextStyle(
                                      color: colors.info,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
