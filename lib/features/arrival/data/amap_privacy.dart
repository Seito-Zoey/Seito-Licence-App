import 'package:shared_preferences/shared_preferences.dart';

/// 高德 SDK 隐私合规开关（持久化用户授权结果）。
/// 未授权时 [AmapPositionSource] 快速失败——SDK 端 `updatePrivacyAgree`
/// 不调等于整体禁用，这里与其对齐。
abstract final class AmapPrivacy {
  static const _key = 'amap_privacy_agreed';
  static bool _agreed = false;

  static bool get agreed => _agreed;

  /// 启动时加载持久化结果（main/app 装配早期调用）。
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _agreed = prefs.getBool(_key) ?? false;
  }

  /// 用户在隐私弹窗点「同意」后调用（同时由调用方下发
  /// updatePrivacyShow/Agree 到 SDK）。
  static Future<void> agree() async {
    _agreed = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }

  /// 撤回授权（设置页/登出清理用）。
  static Future<void> revoke() async {
    _agreed = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
