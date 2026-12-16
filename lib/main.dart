import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/di.dart';
import 'shared/logging/app_bloc_observer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 全局兜底：漏网的 Bloc 异常至少会被记录（不改状态、不弹提示）
  Bloc.observer = AppBlocObserver();
  runApp(
    const AppDependencies(
      child: SeitoLicenceApp(),
    ),
  );
}
