import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seito_licence_app/features/shop/domain/repositories/shop_repository.dart';
import 'package:seito_licence_app/features/shop/views/sn_search_page.dart';
import 'package:seito_licence_app/l10n/generated/app_localizations.dart';
import 'package:seito_licence_app/shared/theme/app_theme.dart';

class _MockShopRepository extends Mock implements ShopRepository {}

Widget _wrap(Widget child) {
  return RepositoryProvider<ShopRepository>(
    create: (_) => _MockShopRepository(),
    child: MaterialApp(
      locale: const Locale('zh', 'TW'),
      theme: AppTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  testWidgets('SnSearchPage lays out without constraint errors', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.runAsync(() async {
      await tester.pumpWidget(_wrap(const SnSearchPage()));
      await tester.pump();
    });
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
