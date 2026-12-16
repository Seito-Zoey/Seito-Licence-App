import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/header_actions.dart';
import '../bloc/parts_search_bloc.dart';
import '../domain/entities/part.dart';
import '../domain/repositories/shop_repository.dart';

/// P10：零件搜索——中英文名模糊匹配，结果按最少存量升序。
class PartsSearchPage extends StatelessWidget {
  const PartsSearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          PartsSearchBloc(shopRepository: context.read<ShopRepository>())
            ..add(const PartsSearchStarted()),
      child: const _PartsSearchView(),
    );
  }
}

class _PartsSearchView extends StatefulWidget {
  const _PartsSearchView();

  @override
  State<_PartsSearchView> createState() => _PartsSearchViewState();
}

class _PartsSearchViewState extends State<_PartsSearchView> {
  static const _pageSize = 20;

  int _visible = _pageSize;
  List<Part>? _lastParts;

  List<Part> _shown(List<Part> parts) =>
      parts.take(_visible).toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.shopPartsTitle),
        actions: const [HeaderActions()],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(Insets.lg),
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  hintText: context.l10n.shopPartsHint,
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                ),
                onChanged: (q) =>
                    context.read<PartsSearchBloc>().add(PartsQueryChanged(q)),
              ),
            ),
            Expanded(
              child: BlocBuilder<PartsSearchBloc, PartsSearchState>(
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
                    (identical(parts, _lastParts)
                            ? true
                            : () {
                                _lastParts = parts;
                                _visible = _pageSize;
                                return true;
                              }()) &&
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
                                    onPressed: () => setState(
                                      () => _visible += _pageSize,
                                    ),
                                    child: Text(
                                      context.l10n.shopPartsLoadMore,
                                    ),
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
