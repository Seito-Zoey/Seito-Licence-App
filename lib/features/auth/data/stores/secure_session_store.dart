import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../shared/logging/app_logger.dart';
import '../../domain/entities/session.dart';
import '../../domain/entities/staff.dart';
import '../../domain/repositories/session_store.dart';

/// 会话持久化：flutter_secure_storage（iOS Keychain / Android EncryptedSharedPreferences，
/// v11 起 Android 默认加密存储）。
/// JSON 序列化 `{token, expiresAt, staff:{staffId,name,nameEn,position}}`，
/// 字段与 POST /auth/otp/verify 的 data 对齐，重启后原样还原。
class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage, AppLogger? logger})
    : _storage = storage ?? const FlutterSecureStorage(),
      _logger = logger ?? const DevAppLogger();

  static const _key = 'auth.session';

  final FlutterSecureStorage _storage;
  final AppLogger _logger;

  @override
  Future<Session?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    Session? session;
    try {
      session = _decode(raw);
    } on Object {
      session = null;
    }
    // 解析不出会话（JSON 坏或关键字段缺失）直接丢弃，
    // 不能让 App 卡在「以为已登录」态
    if (session == null) {
      _logger.warn('auth.session_corrupt');
      await clear();
    }
    return session;
  }

  @override
  Future<void> write(Session session) =>
      _storage.write(key: _key, value: _encode(session));

  @override
  Future<void> clear() => _storage.delete(key: _key);

  static String _encode(Session s) => jsonEncode({
    'token': s.accessToken,
    'expiresAt': s.expiresAt.toUtc().toIso8601String(),
    'staff': {
      'staffId': s.staff.code,
      'name': s.staff.name1,
      'nameEn': s.staff.name2,
      'position': s.staff.position,
    },
  });

  static Session? _decode(String raw) {
    final json = jsonDecode(raw);
    if (json is! Map<String, dynamic>) return null;
    final token = json['token'];
    final expiresAt = DateTime.tryParse('${json['expiresAt']}');
    final staff = json['staff'];
    if (token is! String ||
        token.isEmpty ||
        expiresAt == null ||
        staff is! Map<String, dynamic>) {
      return null;
    }
    final staffId = staff['staffId'];
    // staffId 缺失会产生 'null' 字面量工号，注入 jobs 过滤会异常——按坏数据丢弃
    if (staffId is! String || staffId.isEmpty) return null;
    return Session(
      accessToken: token,
      expiresAt: expiresAt.toLocal(),
      staff: Staff(
        code: staffId,
        name1: '${staff['name'] ?? ''}',
        name2: '${staff['nameEn'] ?? ''}',
        position: '${staff['position'] ?? ''}',
      ),
    );
  }
}
