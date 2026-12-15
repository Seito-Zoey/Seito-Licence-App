import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/l10n/generated/app_localizations.dart';
import 'package:seito_licence_app/shared/error/failure.dart';
import 'package:seito_licence_app/shared/widgets/failure_snack_bar.dart';

Widget _app(Failure failure) => MaterialApp(
  locale: const Locale('zh', 'TW'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () => showFailureSnackBar(context, failure),
        child: const Text('trigger'),
      ),
    ),
  ),
);

Future<void> _tapAndSettle(WidgetTester tester, Failure failure) async {
  await tester.pumpWidget(_app(failure));
  await tester.tap(find.text('trigger'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('已知业务码：SnackBar 显示映射后的文案（无原始码）', (tester) async {
    await _tapAndSettle(
      tester,
      const Failure(FailureCode.jobNotFound, rawCode: 404100),
    );

    expect(find.text('找不到此工單。'), findsOneWidget);
  });

  testWidgets('冲突码：SnackBar 显示资料冲突文案', (tester) async {
    await _tapAndSettle(
      tester,
      const Failure(FailureCode.idempotentConflict, rawCode: 409101),
    );

    expect(find.text('資料衝突，請刷新後重試。'), findsOneWidget);
  });

  testWidgets('未识别码：文案附带原始码便于报障', (tester) async {
    await _tapAndSettle(
      tester,
      const Failure(FailureCode.unknown, rawCode: 403199),
    );

    expect(find.text('發生錯誤，請稍後再試。（403199）'), findsOneWidget);
  });
}
