import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_category.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
import 'package:seito_licence_app/features/today_jobs/widgets/job_card.dart';
import 'package:seito_licence_app/l10n/generated/app_localizations.dart';
import 'package:seito_licence_app/shared/theme/app_theme.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('zh', 'TW')}) {
  return MaterialApp(
    locale: locale,
    theme: AppTheme.light(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

Job _job({
  JobCategory category = JobCategory.urgent,
  DateTime? expectedArriveAt,
}) =>
    Job(
      jobId: 'J1',
      jobNo: '2610-01024',
      shopName: '稻香-尖沙咀店',
      problem: '輕觸電腦無法開機',
      createdAt: DateTime(2026, 12, 14, 9),
      expectedArriveAt: expectedArriveAt ?? DateTime(2026, 12, 14, 16),
      assigneeName: 'Frankie Chan',
      createStaff: 'Frankie Chan',
      category: category,
      distanceMeters: 320,
      myStatus: JobStatus.pending,
    );

/// assets/lang/*.json 是真实文件 I/O，必须在 runAsync 内等待加载完成，
/// 否则 Localizations 未就绪时子树为空、find 命中 0（时序竞态）。
Future<void> _pumpCard(WidgetTester tester, Job job) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(_wrap(JobCard(job: job)));
    await tester.pump();
  });
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('JobCard renders jobNo / badge / distance / expected arrive',
      (tester) async {
    await _pumpCard(tester, _job());

    expect(find.text('2610-01024'), findsOneWidget);
    expect(find.text('緊急'), findsOneWidget);
    expect(find.text('Frankie Chan'), findsOneWidget);
    expect(find.text('距離 320m'), findsOneWidget);
    expect(
      find.textContaining('預計到達：'),
      findsOneWidget,
    );
  });

  testWidgets('JobCard keeps Expected arrive label empty for non-booked jobs',
      (tester) async {
    final job = Job(
      jobId: 'J2',
      jobNo: '2610-01025',
      shopName: '太興-旺角店',
      problem: '卡紙',
      createdAt: DateTime(2026, 12, 14, 10),
      expectedArriveAt: null,
      assigneeName: 'Frankie Chan',
      category: JobCategory.normal,
      distanceMeters: null,
      myStatus: JobStatus.pending,
    );
    await _pumpCard(tester, job);

    // 标签固定显示，时间与距离为空
    expect(find.text('預計到達：'), findsOneWidget);
    expect(find.textContaining('距離'), findsNothing);
  });
}
