import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/auth/data/stores/secure_session_store.dart';
import 'package:seito_licence_app/features/auth/domain/entities/session.dart';
import 'package:seito_licence_app/features/auth/domain/entities/staff.dart';

class _FakeSecureStorage extends FlutterSecureStorage {
  final Map<String, String?> values = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => values[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => values.remove(key);
}

void main() {
  Session sampleSession() => Session(
    accessToken: 'tok-abc',
    expiresAt: DateTime.parse('2026-12-18T10:00:00.000Z'),
    staff: const Staff(
      code: '1000001',
      name1: '陳大文',
      name2: 'Frankie Chan',
      position: 'Field Technician',
    ),
  );

  test('write 后 read 原样还原 session', () async {
    final store = SecureSessionStore(storage: _FakeSecureStorage());
    final session = sampleSession();

    await store.write(session);
    final restored = await store.read();

    expect(restored?.accessToken, session.accessToken);
    expect(restored?.expiresAt, session.expiresAt.toLocal());
    expect(restored?.staff.code, '1000001');
    expect(restored?.staff.name1, '陳大文');
    expect(restored?.staff.name2, 'Frankie Chan');
    expect(restored?.staff.position, 'Field Technician');
  });

  test('无存档返回 null', () async {
    final store = SecureSessionStore(storage: _FakeSecureStorage());
    expect(await store.read(), isNull);
  });

  test('损坏数据返回 null 并清掉坏值', () async {
    final storage = _FakeSecureStorage()..values['auth.session'] = '{bad json';
    final store = SecureSessionStore(storage: storage);

    expect(await store.read(), isNull);
    expect(storage.values.containsKey('auth.session'), isFalse);
  });

  test('staffId 缺失的存档按坏数据处理（不产生 "null" 字面量工号）', () async {
    final storage = _FakeSecureStorage()
      ..values['auth.session'] =
          '{"token":"t","expiresAt":"2099-01-01T00:00:00.000Z",'
          '"staff":{"name":"陳大文"}}';
    final store = SecureSessionStore(storage: storage);

    expect(await store.read(), isNull);
    expect(storage.values.containsKey('auth.session'), isFalse);
  });

  test('clear 删除已存会话', () async {
    final storage = _FakeSecureStorage();
    final store = SecureSessionStore(storage: storage);
    await store.write(sampleSession());

    await store.clear();

    expect(await store.read(), isNull);
  });
}
