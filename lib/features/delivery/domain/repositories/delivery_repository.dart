import '../entities/delivery_info.dart';

/// 维修单交付数据源。实现：
/// - `FakeDeliveryRepository`（MOCK）
/// - `ApiDeliveryRepository`：GET /jobs/:id/delivery → JPG+QR；
///   POST /jobs/:id/delivery/qr → 重新签发。
abstract interface class DeliveryRepository {
  Future<DeliveryInfo> fetchDelivery(String jobId);

  /// QR 过期后「重新產生 QR Code」（服务端签发新时效）。
  Future<DeliveryInfo> regenerateQr(String jobId);
}
