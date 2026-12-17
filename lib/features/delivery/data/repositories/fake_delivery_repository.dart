// MOCK DATA — 演示用假实现，接入 ApiDeliveryRepository 后删除。
import '../../domain/entities/delivery_info.dart';
import '../../domain/repositories/delivery_repository.dart';

/// MOCK：固定 JPG URL + 30 分钟时效 QR；regenerate 重置过期时间。
@Deprecated('MOCK 实现：接入真实后端后删除（USE_FAKE_DATA=false 时改用 Api 实现）')
class FakeDeliveryRepository implements DeliveryRepository {
  static const _ttl = Duration(minutes: 30);

  @override
  Future<DeliveryInfo> fetchDelivery(String jobId) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return DeliveryInfo(
      jobId: jobId,
      jpgUrl: 'https://example.test/sheets/$jobId.jpg',
      qrPayload: 'https://example.test/dl/$jobId?t=mock',
      qrExpiresAt: DateTime.now().add(_ttl),
      recipientPhone: '+85291234567',
      recipientEmail: 'shop@example.hk',
      pastSheets: const [
        PastSheet(
          sheetNo: 'SR300009',
          jpgUrl: 'https://example.test/sheets/SR300009.jpg',
        ),
        PastSheet(
          sheetNo: 'SR300008',
          jpgUrl: 'https://example.test/sheets/SR300008.jpg',
        ),
        PastSheet(
          sheetNo: 'SR300002',
          jpgUrl: 'https://example.test/sheets/SR300002.jpg',
        ),
      ],
    );
  }

  @override
  Future<DeliveryInfo> regenerateQr(String jobId) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return DeliveryInfo(
      jobId: jobId,
      jpgUrl: 'https://example.test/sheets/$jobId.jpg',
      qrPayload:
          'https://example.test/dl/$jobId?t=${DateTime.now().millisecondsSinceEpoch}',
      qrExpiresAt: DateTime.now().add(_ttl),
    );
  }
}
