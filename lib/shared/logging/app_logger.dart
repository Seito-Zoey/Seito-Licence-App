import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// 结构化日志接口：Domain/Bloc 只依赖它。字段走 map，禁拼字符串、禁记 PII
/// （客户姓名、电话、地址、签名、坐标原文、token 一律不落日志）。
abstract interface class AppLogger {
  void info(String event, [Map<String, Object?> fields = const {}]);
  void warn(String event, [Map<String, Object?> fields = const {}]);
  void error(
    String event, [
    Map<String, Object?> fields = const {},
    Object? error,
    StackTrace? stackTrace,
  ]);
}

final class DevAppLogger implements AppLogger {
  const DevAppLogger();

  @override
  void info(String event, [Map<String, Object?> fields = const {}]) =>
      _log('INFO', event, fields);

  @override
  void warn(String event, [Map<String, Object?> fields = const {}]) =>
      _log('WARN', event, fields);

  @override
  void error(
    String event, [
    Map<String, Object?> fields = const {},
    Object? error,
    StackTrace? stackTrace,
  ]) => _log('ERROR', event, fields, error: error, stackTrace: stackTrace);

  void _log(
    String level,
    String event,
    Map<String, Object?> fields, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      event,
      name: 'seito.$level',
      error: error,
      stackTrace: stackTrace,
      time: DateTime.now(),
    );
    if (fields.isNotEmpty) {
      developer.log('  $fields', name: 'seito.$level');
    }
    // developer.log 只进 logcat(seito.*)，flutter run 控制台看不到；
    // debugPrint 双写一份到 flutter tag，方便联调时直接看
    debugPrint('[seito.$level] $event $fields');
  }
}
