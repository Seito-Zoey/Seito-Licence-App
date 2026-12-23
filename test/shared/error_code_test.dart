import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/l10n/generated/app_localizations.dart';
import 'package:seito_licence_app/shared/error/failure.dart';
import 'package:seito_licence_app/shared/l10n/failure_l10n.dart';
import 'package:seito_licence_app/shared/network/api_exception.dart';

void main() {
  group('ApiException.failureCodeFrom (docs/03 §1.2)', () {
    const cases = <int, FailureCode>{
      400100: FailureCode.badRequest,
      400101: FailureCode.idempotentConflict,
      400102: FailureCode.noEmailBound,
      401100: FailureCode.unauthorized,
      401101: FailureCode.sessionRevoked,
      401102: FailureCode.sessionExpired,
      401103: FailureCode.otpInvalid,
      401104: FailureCode.otpExpired,
      401105: FailureCode.otpAttemptsExceeded,
      403100: FailureCode.forbidden,
      403101: FailureCode.geofenceReject,
      403102: FailureCode.illegalTransition,
      403103: FailureCode.forbidden,
      404000: FailureCode.notFound,
      404100: FailureCode.jobNotFound,
      404101: FailureCode.notFound,
      404102: FailureCode.notFound,
      404103: FailureCode.notFound,
      404104: FailureCode.staffNotFound,
      404105: FailureCode.notFound,
      404106: FailureCode.notFound,
      404107: FailureCode.notFound,
      409000: FailureCode.idempotentConflict,
      409100: FailureCode.idempotentConflict,
      409101: FailureCode.idempotentConflict,
      409200: FailureCode.sessionOccupied,
      413100: FailureCode.fileTooLarge,
      415100: FailureCode.unsupportedMediaType,
      429100: FailureCode.rateLimited,
      429200: FailureCode.rateLimited,
      500100: FailureCode.server,
      500101: FailureCode.server,
      501000: FailureCode.notImplemented,
    };

    for (final entry in cases.entries) {
      test('${entry.key} -> ${entry.value.name}', () {
        expect(ApiException.failureCodeFrom(entry.key), entry.value);
      });
    }

    test('unlisted 4xx falls back to unknown', () {
      expect(ApiException.failureCodeFrom(403199), FailureCode.unknown);
      expect(ApiException.failureCodeFrom(499999), FailureCode.unknown);
    });

    test('unlisted 5xx falls back to server', () {
      expect(ApiException.failureCodeFrom(500999), FailureCode.server);
      expect(ApiException.failureCodeFrom(599999), FailureCode.server);
    });
  });

  group('messageForFailure fallback', () {
    Future<String?> pumpAndRead(Failure failure, WidgetTester tester) async {
      String? text;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh', 'TW'),
          home: Builder(
            builder: (context) {
              text = context.messageForFailure(failure);
              return const SizedBox();
            },
          ),
        ),
      );
      return text;
    }

    testWidgets('unknown code appends raw envelope code', (tester) async {
      final text = await pumpAndRead(
        const Failure(FailureCode.unknown, rawCode: 403199),
        tester,
      );
      expect(text, contains('403199'));
    });

    testWidgets('known code shows mapped copy without raw code', (tester) async {
      final text = await pumpAndRead(
        const Failure(FailureCode.geofenceReject, rawCode: 403101),
        tester,
      );
      expect(text, contains('100'));
      expect(text, isNot(contains('403101')));
    });

    testWidgets('otpInvalid with remainingAttempts shows attempts left', (
      tester,
    ) async {
      final text = await pumpAndRead(
        const Failure(
          FailureCode.otpInvalid,
          rawCode: 401103,
          remainingAttempts: 2,
        ),
        tester,
      );
      expect(text, contains('2'));
    });

    testWidgets('unknown without rawCode falls back to generic copy', (
      tester,
    ) async {
      final text = await pumpAndRead(
        const Failure(FailureCode.unknown),
        tester,
      );
      expect(text, isNotNull);
      expect(text, isNot(contains('(')));
    });

    testWidgets('every FailureCode has a non-empty message', (tester) async {
      for (final code in FailureCode.values) {
        final text = await pumpAndRead(Failure(code), tester);
        expect(text, isNotNull, reason: code.name);
        expect(text, isNotEmpty, reason: code.name);
      }
    });
  });
}
