import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seito_licence_app/shared/network/job_event_gateway.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class _FakeSocket extends Mock implements io.Socket {}

/// on() 返回 unsubscribe 闭包（socket.onConnect 内部委托 on('connect', cb)）——
/// mocktail 默认返回 null 会炸类型，统一 stub。
_FakeSocket _fakeSocket() {
  final s = _FakeSocket();
  when(() => s.on(any(), any())).thenAnswer((_) => () {});
  return s;
}

/// 登出 → WebSocket 断开 → 再登录 → 重连（新握手带新 token）的闭环验证。
/// app.dart 的 AuthBloc 监听负责调 connect/disconnect；这里测 gateway 侧契约。
void main() {
  group('JobEventGateway connect/disconnect 闭环', () {
    test('connect → 建 socket 握手带 token；disconnect → dispose + 离线态', () async {
      final socket = _fakeSocket();
      var opens = 0;
      String? authedToken;
      final gateway = JobEventGateway(
        url: 'ws://test/ws',
        tokenProvider: () async => 'tok-1',
        socketFactory: (url, options) {
          opens++;
          authedToken = '${options['auth']?['token']}';
          return socket;
        },
      );

      final states = <bool>[];
      final sub = gateway.connection.listen(states.add);

      gateway.connect();
      await Future<void>.delayed(Duration.zero);

      expect(opens, 1);
      expect(authedToken, 'tok-1');
      // 事件类型订阅完成（7 工单类型 + session.revoked）
      verify(() => socket.onConnect(any()));
      verify(() => socket.onDisconnect(any()));
      verify(() => socket.on('session.revoked', any())).called(1);
      verify(() => socket.on('job.reassigned', any())).called(1);

      gateway.disconnect();
      await Future<void>.delayed(Duration.zero);
      verify(() => socket.dispose()).called(1);
      expect(states, [false]);

      await sub.cancel();
      gateway.dispose();
    });

    test('断开期间收到 connect() 又 disconnect()（token 拉取中）→ 不建连接', () async {
      var opens = 0;
      final completer = Completer<String?>();
      final gateway = JobEventGateway(
        url: 'ws://test/ws',
        tokenProvider: () => completer.future,
        socketFactory: (_, _) {
          opens++;
          return _fakeSocket();
        },
      );

      gateway.connect();
      gateway.disconnect(); // token 还在拉取
      completer.complete('tok');
      await Future<void>.delayed(Duration.zero);

      expect(opens, 0);
      gateway.dispose();
    });

    test('再登录 connect() → 全新 socket，握手带新 token（旧 socket 不复用）', () async {
      var opens = 0;
      final tokens = <String?>[];
      final sockets = <_FakeSocket>[];
      var token = 'tok-1';
      final gateway = JobEventGateway(
        url: 'ws://test/ws',
        tokenProvider: () async => token,
        socketFactory: (_, options) {
          opens++;
          tokens.add('${options['auth']?['token']}');
          final s = _fakeSocket();
          sockets.add(s);
          return s;
        },
      );

      // 登录会话 1
      gateway.connect();
      await Future<void>.delayed(Duration.zero);

      // 登出
      gateway.disconnect();

      // 登录会话 2（新 token）
      token = 'tok-2';
      gateway.connect();
      await Future<void>.delayed(Duration.zero);

      expect(opens, 2);
      expect(tokens, ['tok-1', 'tok-2']);
      verify(() => sockets[0].dispose()).called(1);

      gateway.dispose();
    });

    test('未建连时 disconnect() 是安全的 no-op', () {
      final gateway = JobEventGateway(
        url: 'ws://test/ws',
        socketFactory: (_, _) => _fakeSocket(),
      );
      gateway.disconnect(); // 不应抛
      gateway.dispose();
    });
  });
}
