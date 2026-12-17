import 'dart:io' show Platform;

/// API 地址：用 `--dart-define=API_BASE_URL=...` 覆盖，不改代码切环境。
/// 默认值按平台区分：Android 模拟器 10.0.2.2 指向宿主机。
abstract final class ApiConfig {
  static const _defaultAndroid = 'http://192.168.9.59:3000/api';
  static const _defaultOther = 'http://192.168.9.59:3000/api';

  static final String baseUrl =
      const String.fromEnvironment('API_BASE_URL', defaultValue: '').isNotEmpty
      ? const String.fromEnvironment('API_BASE_URL')
      : _default;

  /// Socket.IO 命名空间地址：由 baseUrl 的 origin 派生（/api → /ws）
  static String get wsUrl => Uri.parse(baseUrl).replace(path: '/ws').toString();

  static String get _default =>
      Platform.isAndroid ? _defaultAndroid : _defaultOther;
}
