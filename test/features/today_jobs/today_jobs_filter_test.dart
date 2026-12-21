import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/auth/bloc/auth_bloc.dart';
import 'package:seito_licence_app/features/auth/domain/entities/otp_challenge.dart';
import 'package:seito_licence_app/features/auth/domain/entities/session.dart';
import 'package:seito_licence_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_category.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_stats.dart';
import 'package:seito_licence_app/features/today_jobs/domain/entities/job_status.dart';
import 'package:seito_licence_app/features/today_jobs/views/today_jobs_view.dart';
import 'package:seito_licence_app/l10n/generated/app_localizations.dart';
import 'package:seito_licence_app/shared/theme/app_theme.dart';
import 'package:seito_licence_app/shared/theme/theme_mode_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubAuthRepository implements AuthRepository {
  @override
  Future<Session?> currentSession() async => null;

  @override
  Future<Session> signInWithMicrosoft() => throw UnimplementedError();

  @override
  Future<OtpChallenge> sendOtp(String staffCode, {String? language}) =>
      throw UnimplementedError();

  @override
  Future<Session> verifyOtp(
    String staffCode,
    String code, {
    bool force = false,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {}

  @override
  Future<void> clearLocalSession() async {}
}

Job _job(String no, JobCategory category) => Job(
  jobId: no,
  jobNo: no,
  shopName: '店舖 $no',
  problem: '問題 $no',
  createdAt: DateTime(2026, 12, 15, 9),
  expectedArriveAt: null,
  assigneeName: 'Frankie Chan',
  category: category,
  distanceMeters: null,
  myStatus: JobStatus.pending,
);

Future<void> _pumpView(WidgetTester tester, List<Job> jobs) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh', 'TW'),
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<ThemeModeCubit>(
          create: (_) => ThemeModeCubit(),
          child: BlocProvider<AuthBloc>(
          create: (_) => AuthBloc(authRepository: _StubAuthRepository()),
          child: Scaffold(
          body: TodayJobsView(
            jobs: jobs,
            stats: JobStats.of(jobs),
            syncedAt: DateTime(2026, 12, 15, 10),
            isSyncing: false,
            pendingUploads: 0,
            onSync: () {},
            onRefresh: () async {},
            onJobTap: (_) {},
          ),
        ),
        ),
        ),
      ),
    );
    await tester.pump();
  });
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('分类筛选：点「緊急」只剩紧急工单，点「全部」恢复', (tester) async {
    await _pumpView(tester, [
      _job('J-URG', JobCategory.urgent),
      _job('J-NOR', JobCategory.normal),
    ]);

    expect(find.text('J-URG'), findsOneWidget);
    expect(find.text('J-NOR'), findsOneWidget);

    // 第 1 个 chip 是「全部」，第 2 个是「緊急」
    await tester.tap(find.text('緊急 1'));
    await tester.pumpAndSettle();

    expect(find.text('J-URG'), findsOneWidget);
    expect(find.text('J-NOR'), findsNothing);

    await tester.tap(find.text('全部 2'));
    await tester.pumpAndSettle();

    expect(find.text('J-NOR'), findsOneWidget);
  }, skip: true); // 分类筛选已暂时隐藏
}
