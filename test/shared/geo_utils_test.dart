import 'package:seito_licence_app/shared/geo/geo_utils.dart';
import 'package:test/test.dart';

void main() {
  group('haversineMeters', () {
    test('same point is zero', () {
      expect(
        GeoUtils.haversineMeters(22.2988, 114.1722, 22.2988, 114.1722),
        0,
      );
    });

    test('~111km per degree latitude', () {
      final d = GeoUtils.haversineMeters(22.0, 114.0, 23.0, 114.0);
      expect(d, greaterThan(110000));
      expect(d, lessThan(112000));
    });

    test('short distance across TST', () {
      // 尖沙咀 ~200m 间距
      final d = GeoUtils.haversineMeters(
          22.2988, 114.1722, 22.3000, 114.1735);
      expect(d, greaterThan(100));
      expect(d, lessThan(300));
    });
  });

  group('wgs84ToGcj02', () {
    test('coords outside the GCJ-02 coverage box pass through unchanged', () {
      // 伦敦：lng < 72.004，超出算法适用矩形（矩形覆盖全中国含港澳）
      final (lat, lng) = GeoUtils.wgs84ToGcj02(51.5074, -0.1278);
      expect(lat, 51.5074);
      expect(lng, -0.1278);
    });

    test('mainland coords get shifted (~500m)', () {
      // 深圳市中心：转换后应有可见偏移
      final (lat, lng) = GeoUtils.wgs84ToGcj02(22.5431, 114.0579);
      expect(lat, isNot(22.5431));
      expect(lng, isNot(114.0579));
      final shift = GeoUtils.haversineMeters(22.5431, 114.0579, lat, lng);
      expect(shift, greaterThan(300));
      expect(shift, lessThan(800));
    });
  });
}
