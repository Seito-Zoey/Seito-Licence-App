import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'app/di.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // DateFormat 的本地化符号（EEE 星期名、MMM 月名）需显式初始化，否则非 en 会抛 LocaleDataException
  await initializeDateFormatting();
  runApp(const AppDependencies(child: SeitoLicenceApp()));
}
