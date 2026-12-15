import '../entities/push_message.dart';

/// 推送通道抽象（内地预留：HK/MO=FCM，内地 Android=厂商通道 UniPush）。
/// 实现：`FcmPushGateway` / `UniPushGateway`（内地）/ `NoopPushGateway`。
abstract interface class PushGateway {
  /// 初始化通道（权限请求+token 注册）。幂等。
  Future<void> init();

  /// 设备 token（登录后随 device 注册上报服务端）。
  Future<String?> getToken();

  /// 前台/后台点开的业务消息流。
  Stream<PushMessage> get messages;
}
