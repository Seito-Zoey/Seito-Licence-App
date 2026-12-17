import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/bloc/auth_event.dart';
import '../features/auth/bloc/auth_state.dart';
import '../features/auth/domain/entities/session.dart';
import '../features/today_jobs/data/repositories/api_jobs_repository.dart';
import '../features/today_jobs/domain/repositories/jobs_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../shared/l10n/language_file_codec.dart';
import '../shared/network/job_event_gateway.dart';
import '../shared/l10n/locale_cubit.dart';
import '../shared/theme/app_theme.dart';
import '../shared/theme/theme_mode_cubit.dart';
import 'router.dart';

/// App 根：主题 + i18n + go_router。
/// 文案唯一来源 lib/l10n/app_*.arb，由 flutter gen-l10n 生成强类型入口。
class SeitoLicenceApp extends StatefulWidget {
  const SeitoLicenceApp({super.key});

  @override
  State<SeitoLicenceApp> createState() => _SeitoLicenceAppState();
}

class _SeitoLicenceAppState extends State<SeitoLicenceApp> {
  late final _router = createRouter(context.read<AuthBloc>());
  StreamSubscription<SessionRevokedEvent>? _revokedSub;

  @override
  void initState() {
    super.initState();
    // session.revoked（app-api-guide §9）：被新设备顶号立即失效，
    // 不用等下一次 HTTP 请求的 401101 兜底
    final authBloc = context.read<AuthBloc>();
    _revokedSub = context.read<JobEventSource>().sessionRevoked.listen((_) {
      if (authBloc.state is AuthAuthenticated) {
        authBloc.add(const AuthSessionInvalidated(SessionEndReason.kicked));
      }
    });
  }

  @override
  void dispose() {
    _revokedSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => LocaleCubit()),
        BlocProvider(create: (_) => ThemeModeCubit()),
      ],
      child: BlocBuilder<LocaleCubit, Locale?>(
        builder: (context, locale) => BlocBuilder<ThemeModeCubit, ThemeMode>(
          builder: (context, themeMode) =>
              // 会话建立/退出时把 staffId 同步给工单仓库（/jobs/today?staffId= 过滤），
              // 同时拉起/断开实时推送 socket（未登录不连，全量广播是纯噪音）
              BlocListener<AuthBloc, AuthState>(
            listenWhen: (p, c) => p != c,
            listener: (context, state) {
              final repo = context.read<JobsRepository>();
              if (repo is ApiJobsRepository) {
                repo.staffId = state is AuthAuthenticated
                    ? state.session.staff.code
                    : null;
                final events = context.read<JobEventSource>();
                if (state is AuthAuthenticated) {
                  events.connect();
                } else {
                  // 登出/互踢/过期：断 socket + 清空工单内存缓存，
                  // 防止下一账号看到上一人的列表
                  events.disconnect();
                  repo.clearLocalState();
                }
              }
            },
            child: MaterialApp.router(
              routerConfig: _router,
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: themeMode,
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: LanguageFileCodec.supportedLocales,
              localeResolutionCallback: (device, supported) {
                if (device == null) return supported.first;
                // zh_HK/zh_MO → 繁体；其余 zh_* → 简体兜底按 codec 规则
                final fileValue = LanguageFileCodec.fileValueForLocale(device);
                return LanguageFileCodec.localeForFileValue(fileValue) ??
                    supported.first;
              },
              debugShowCheckedModeBanner: false,
            ),
          ),
        ),
      ),
    );
  }
}
