import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/auth/data/repositories/api_auth_repository.dart';
import 'package:seito_licence_app/features/auth/domain/entities/session.dart';
import 'package:seito_licence_app/features/auth/domain/entities/staff.dart';
import 'package:seito_licence_app/features/auth/domain/repositories/session_store.dart';
import 'package:seito_licence_app/shared/network/api_client.dart';

class _FakeApi extends ApiClient {
  _FakeApi({this.onPost}) : super(tokenProvider: () async => null);

  final Future<Object?> Function(String path, Object? body)? onPost;
  String? lastPath;
  Object? lastBody;

  @override
  Future<Object?> post(String path, {Object? body}) async {
    lastPath = path;
    lastBody = body;
    return onPost?.call(path, body) ??
        {
          'emailMasked': 'm***@seitopos.com',
          'expiresAt': '2026-12-17T10:00:00.000Z',
        };
  }
}

class _MemorySessionStore implements SessionStore {
  Session? session;

  @override
  Future<Session?> read() async => session;

  @override
  Future<void> write(Session s) async => session = s;

  @override
  Future<void> clear() async => session = null;
}

void main() {
  group('sendOtp (POST /auth/otp/send)', () {
    test('工号不足 7 位时前缀补零后提交 staffId', () async {
      final api = _FakeApi();
      final repo = ApiAuthRepository(api, _MemorySessionStore());

      await repo.sendOtp('1234');

      expect(api.lastPath, '/auth/otp/send');
      expect(api.lastBody, {'staffId': '0001234'});
    });

    test('language 透传进请求体；缺省不带该字段（服务端回退 zh-TW）', () async {
      final api = _FakeApi();
      final repo = ApiAuthRepository(api, _MemorySessionStore());

      await repo.sendOtp('1000001', language: 'zh-CN');
      expect(
        api.lastBody,
        {'staffId': '1000001', 'language': 'zh-CN'},
      );

      await repo.sendOtp('1000001');
      expect(api.lastBody, {'staffId': '1000001'});
    });

    test('应解析 emailMasked 与 expiresAt', () async {
      final api = _FakeApi(
        onPost: (_, _) async => {
          'emailMasked': 'm***@seitopos.com',
          'expiresAt': '2026-12-17T10:00:00.000Z',
        },
      );
      final repo = ApiAuthRepository(api, _MemorySessionStore());

      final challenge = await repo.sendOtp('1000001');

      expect(challenge.staffCode, '1000001');
      expect(challenge.emailMasked, 'm***@seitopos.com');
      expect(
        challenge.expiresAt,
        DateTime.parse('2026-12-17T10:00:00.000Z').toLocal(),
      );
      expect(challenge.resendAfterSec, greaterThan(0));
    });

    test('cooldownEndsAt 派生 resendAfterSec；缺省回退 60s', () async {
      final api = _FakeApi(
        onPost: (_, _) async => {
          'emailMasked': 'm***@seitopos.com',
          'expiresAt': '2026-12-17T10:00:00.000Z',
          'cooldownEndsAt': DateTime.now()
              .add(const Duration(seconds: 45))
              .toUtc()
              .toIso8601String(),
        },
      );
      final repo = ApiAuthRepository(api, _MemorySessionStore());

      final challenge = await repo.sendOtp('1000001');
      expect(challenge.resendAfterSec, inInclusiveRange(40, 45));

      final fallback = await ApiAuthRepository(
        _FakeApi(),
        _MemorySessionStore(),
      ).sendOtp('1000001');
      expect(fallback.resendAfterSec, 60);
    });
  });

  group('verifyOtp (POST /auth/otp/verify)', () {
    Map<String, dynamic> payload() => {
      'token': 'tok-abc',
      'expiresAt': '2026-12-18T10:00:00.000Z',
      'staff': {
        'staffId': '1000001',
        'name': '陳大文',
        'nameEn': 'Frankie Chan',
        'position': 'Field Technician',
        'initials': 'FC',
      },
    };

    test('提交 staffId + code，解析 token/expiresAt/staff 并落会话存储', () async {
      final api = _FakeApi(onPost: (_, _) async => payload());
      final store = _MemorySessionStore();
      final repo = ApiAuthRepository(api, store);

      final session = await repo.verifyOtp('1000001', '246810');

      expect(api.lastPath, '/auth/otp/verify');
      expect(api.lastBody, {'staffId': '1000001', 'code': '246810'});
      expect(session.accessToken, 'tok-abc');
      expect(
        session.expiresAt,
        DateTime.parse('2026-12-18T10:00:00.000Z').toLocal(),
      );
      expect(session.staff.code, '1000001');
      expect(session.staff.name1, '陳大文');
      expect(session.staff.name2, 'Frankie Chan');
      expect(session.staff.position, 'Field Technician');
      expect(session.staff.initials, 'FC');
      expect(store.session, session);
    });

    test('force=true 时 body 带 force 字段（409200 确认后重试）', () async {
      final api = _FakeApi(onPost: (_, _) async => payload());
      final store = _MemorySessionStore();
      final repo = ApiAuthRepository(api, store);

      await repo.verifyOtp('1000001', '246810', force: true);

      expect(api.lastBody, {
        'staffId': '1000001',
        'code': '246810',
        'force': true,
      });
      expect(store.session, isNotNull);
    });

    test('缺 token 的回执抛 FormatException 且不写会话', () async {
      final api = _FakeApi(
        onPost: (_, _) async => {
          'expiresAt': '2026-12-18T10:00:00.000Z',
          'staff': {'staffId': '1000001'},
        },
      );
      final store = _MemorySessionStore();
      final repo = ApiAuthRepository(api, store);

      await expectLater(
        repo.verifyOtp('1000001', '000000'),
        throwsA(isA<FormatException>()),
      );
      expect(store.session, isNull);
    });

    test('staff 缺 staffId（空工号）→ FormatException 且不写会话', () async {
      final api = _FakeApi(
        onPost: (_, _) async => {
          'token': 'tok-abc',
          'expiresAt': '2026-12-18T10:00:00.000Z',
          'staff': {'name': '陳大文'},
        },
      );
      final store = _MemorySessionStore();
      final repo = ApiAuthRepository(api, store);

      await expectLater(
        repo.verifyOtp('1000001', '246810'),
        throwsA(isA<FormatException>()),
      );
      expect(store.session, isNull);
    });
  });

  group('currentSession / signOut', () {
    Session live() => Session(
      accessToken: 't',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
      staff: const Staff(
        code: '1000001',
        name1: '陳大文',
        name2: 'Frankie Chan',
        position: 'Field Technician',
      ),
    );

    test('currentSession 返回已存会话', () async {
      final store = _MemorySessionStore()..session = live();
      final repo = ApiAuthRepository(_FakeApi(), store);
      expect(await repo.currentSession(), store.session);
    });

    test('signOut 先 POST /auth/logout 再清本地会话', () async {
      final api = _FakeApi();
      final store = _MemorySessionStore()..session = live();
      final repo = ApiAuthRepository(api, store);

      await repo.signOut();

      expect(api.lastPath, '/auth/logout');
      expect(await repo.currentSession(), isNull);
    });

    test('logout 接口失败仍清本地会话（断网/token 已死不阻断登出）', () async {
      final api = _FakeApi(onPost: (_, _) => throw Exception('network'));
      final store = _MemorySessionStore()..session = live();
      final repo = ApiAuthRepository(api, store);

      await repo.signOut();

      expect(api.lastPath, '/auth/logout');
      expect(await repo.currentSession(), isNull);
    });

    test('clearLocalSession 只清本地不发请求（互踢/过期路径）', () async {
      final api = _FakeApi();
      final store = _MemorySessionStore()..session = live();
      final repo = ApiAuthRepository(api, store);

      await repo.clearLocalSession();

      expect(api.lastPath, isNull);
      expect(await repo.currentSession(), isNull);
    });
  });
}
