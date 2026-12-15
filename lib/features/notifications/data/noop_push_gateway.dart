// MOCK — Firebase 未接入前的空实现；接入后改注 FcmPushGateway。
import '../domain/entities/push_message.dart';
import '../domain/repositories/push_gateway.dart';

class NoopPushGateway implements PushGateway {
  @override
  Future<void> init() async {}

  @override
  Future<String?> getToken() async => null;

  @override
  Stream<PushMessage> get messages => const Stream.empty();
}
