import '../../../../shared/logging/app_logger.dart';
import '../../../today_jobs/domain/entities/job.dart';
import '../repositories/shop_repository.dart';

/// P05/P06 打开时补门店坐标（guide §7.2.1）。
/// 工单载荷 shop.lat/lng 坐标系不可信（mainland 门店在服务端可能存 GCJ-02），
/// 权威来源是 location 接口——它带 coordSystem 声明；载荷坐标仅作兜底。
/// 补上后 P06 围栏/距离/地图、P21 签名页 GeofenceCubit 自动激活；
/// 取不到（无地址/geocode 失败/超时/门店 404）保持原 job，走免围栏降级。
class ResolveJobShopLocation {
  const ResolveJobShopLocation(
    this._shopRepository, {
    AppLogger? logger,
    Duration timeout = const Duration(seconds: 3),
  }) : _logger = logger ?? const DevAppLogger(),
       _timeout = timeout;

  final ShopRepository _shopRepository;
  final AppLogger _logger;
  final Duration _timeout;

  Future<Job> call(Job job) async {
    final shopCode = job.shopCode;
    if (shopCode == null || shopCode.isEmpty) return job;
    try {
      final loc = await _shopRepository
          .fetchShopLocation(shopCode)
          .timeout(_timeout);
      if (loc == null || !loc.hasCoords) {
        _logger.info('shop.location_empty', {
          'jobId': job.jobId,
          'shopCode': shopCode,
          'accuracy': loc?.accuracy,
        });
        return job;
      }
      _logger.info('shop.location_resolved', {
        'jobId': job.jobId,
        'shopCode': shopCode,
        'accuracy': loc.accuracy,
        'coordSystem': loc.coordSystem,
        // 坐标截 3 位小数（~110m）：AppLogger 禁落坐标原文；
        // 粒度仍够分辨 GCJ-02/WGS-84 的 ~600m 偏移
        'lat': loc.lat == null
            ? null
            : double.parse(loc.lat!.toStringAsFixed(3)),
        'lng': loc.lng == null
            ? null
            : double.parse(loc.lng!.toStringAsFixed(3)),
      });
      return job.copyWith(
        shopLat: loc.lat,
        shopLng: loc.lng,
        shopCoordsVerified: true,
      );
    } on Object catch (e) {
      // 坐标是增强不是阻塞项：失败保持免围栏降级
      _logger.warn('shop.location_resolve_failed', {
        'jobId': job.jobId,
        'shopCode': shopCode,
        'error': e.toString(),
      });
      return job;
    }
  }
}
