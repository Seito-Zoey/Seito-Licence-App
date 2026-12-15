import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../l10n/generated/app_localizations.dart';
import '../shared/l10n/language_file_codec.dart';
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

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => LocaleCubit()),
        BlocProvider(create: (_) => ThemeModeCubit()),
      ],
      child: BlocBuilder<LocaleCubit, Locale?>(
        builder: (context, locale) => BlocBuilder<ThemeModeCubit, ThemeMode>(
          builder: (context, themeMode) => MaterialApp.router(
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
    );
  }
}
