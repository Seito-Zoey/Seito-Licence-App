import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/bloc/auth_event.dart';
import '../features/auth/bloc/auth_state.dart';
import '../features/auth/domain/entities/session.dart';
import '../features/today_jobs/bloc/today_jobs_bloc.dart';
import '../features/today_jobs/bloc/today_jobs_event.dart';
import '../features/today_jobs/data/repositories/api_jobs_repository.dart';
import '../features/today_jobs/domain/repositories/jobs_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../shared/l10n/language_file_codec.dart';
import '../shared/network/job_event_gateway.dart';
import '../shared/widgets/amap_consent_gate.dart';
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
    // BlocListener 只回放订阅后的迁移：session 恢复若先于监听器挂载
    // 就到 Authenticated，这里按当前态补首次拉取（未到则交给监听器）
    if (authBloc.state is AuthAuthenticated) {
      context.read<TodayJobsBloc>().add(const TodayJobsStarted());
    }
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
              // 会话建立/退出时把 staffId 同步给工单仓库（job.reassigned 归属过滤），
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
                  // 会话建立后才允许首次拉工单——提前拉只会拿到 401100
                  context.read<TodayJobsBloc>().add(const TodayJobsStarted());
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
              // 高德隐私授权门：配了 AMAP_ANDROID_KEY 且未授权时首帧后弹一次；
              // 授权前 AmapPositionSource 快速失败，不影响 Geolocator 通道
              builder: (context, child) =>
                  AmapConsentGate(child: child ?? const SizedBox.shrink()),
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: themeMode,
              // 未手动选过时预设繁中（不跟随系统语言，与服务端
              // otp/send 缺省回退 zh-TW 对齐）；切换器只有 繁/简/EN 三项。
              // TODO(api): 预留——待服务端下发账号/系统语言（当前接口没有）
              // 后以服务端值为准初始化；在此前端先自行预设 zh-TW。
              locale: locale ?? LanguageFileCodec.supportedLocales.first,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: LanguageFileCodec.supportedLocales,
              debugShowCheckedModeBanner: false,
            ),
          ),
        ),
      ),
    );
  }
}
