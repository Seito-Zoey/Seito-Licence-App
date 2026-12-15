import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../domain/entities/push_message.dart';
import '../domain/repositories/push_gateway.dart';

/// FCM 通道（HK/MO Android + 双端 iOS via APNs）。
/// 前置：`flutterfire configure` 生成 firebase_options.dart 并
/// 在 main() 里 `Firebase.initializeApp`；未初始化时 init() 直接返回。
class FcmPushGateway implements PushGateway {
  FcmPushGateway();

  final _controller = StreamController<PushMessage>.broadcast();
  StreamSubscription<RemoteMessage>? _sub;

  bool get _ready => Firebase.apps.isNotEmpty;

  @override
  Future<void> init() async {
    if (!_ready) return;
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    _sub ??= FirebaseMessaging.onMessage.listen(_emit);
    FirebaseMessaging.onMessageOpenedApp.listen(_emit);
  }

  @override
  Future<String?> getToken() async {
    if (!_ready) return null;
    await FirebaseMessaging.instance.register();
    return FirebaseMessaging.instance.onRegistered.first;
  }

  @override
  Stream<PushMessage> get messages => _controller.stream;

  void _emit(RemoteMessage m) {
    _controller.add(
      PushMessage(
        type: PushMessage.parseType(m.data['type'] as String?),
        jobId: m.data['jobId'] as String?,
        traceId: m.data['traceId'] as String?,
        title: m.notification?.title,
        body: m.notification?.body,
      ),
    );
  }
}
