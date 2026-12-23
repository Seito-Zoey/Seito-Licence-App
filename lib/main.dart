import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'app/di.dart';
import 'features/arrival/data/amap_privacy.dart';
import 'shared/logging/app_bloc_observer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // DateFormat 的本地化符号（EEE 星期名、MMM 月名）需显式初始化，否则非 en 会抛 LocaleDataException
  await initializeDateFormatting();
  // 高德隐私授权状态（未授权时 AmapPositionSource 快速失败走竞速兜底）
  await AmapPrivacy.load();
  // 全局兜底：漏网的 Bloc 异常至少会被记录（不改状态、不弹提示）
  Bloc.observer = AppBlocObserver();
  runApp(
    const AppDependencies(
      child: SeitoLicenceApp(),
    ),
  );
}
