import 'dart:math' as math;

/// 地理计算（纯 Dart，无 Flutter 依赖）：
/// - 距离一律在 WGS-84 下算（服务端坐标、GPS 原始值都是 WGS-84）
/// - GCJ-02 只用于内地门店在高德底图上的渲染，不参与围栏判定
abstract final class GeoUtils {
  /// Haversine 球面距离（米）。
  static double haversineMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371000.0; // 地球半径（米）
    final dLat = _rad(lat2 - lat1);
    final dLng = _rad(lng2 - lng1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat1)) *
            math.cos(_rad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static double _rad(double deg) => deg * math.pi / 180;

  /// GCJ-02 → WGS-84（差值法）：服务端 /shops/{code}/location 下发
  /// 的 GCJ-02 门店坐标转回 WGS-84 再进围栏/距离计算。
  /// 近似误差 ~1-5m，100m 围栏场景足够。
  static (double lat, double lng) gcj02ToWgs84(double lat, double lng) {
    if (outOfChina(lat, lng)) return (lat, lng);
    final (gLat, gLng) = wgs84ToGcj02(lat, lng);
    return (lat * 2 - gLat, lng * 2 - gLng);
  }

  /// 坐标是否在 GCJ-02 算法适用矩形外。
  /// 注意：矩形覆盖全中国含港澳（高德在港瓦片同样是火星坐标），
  /// 只有矩形外的点才原样返回。
  static bool outOfChina(double lat, double lng) =>
      lng < 72.004 || lng > 137.8347 || lat < 0.8293 || lat > 55.8271;

  /// WGS-84 → GCJ-02（火星坐标）。境外坐标原样返回。
  /// 标准算法，误差 < 1m，足够围栏/地图渲染。
  static (double lat, double lng) wgs84ToGcj02(double lat, double lng) {
    if (outOfChina(lat, lng)) return (lat, lng);
    const a = 6378245.0; // 克拉索夫斯基椭球长半轴
    const ee = 0.00669342162296594323; // 偏心率平方
    var dLat = _transformLat(lng - 105.0, lat - 35.0);
    var dLng = _transformLng(lng - 105.0, lat - 35.0);
    final radLat = _rad(lat);
    var magic = math.sin(radLat);
    magic = 1 - ee * magic * magic;
    final sqrtMagic = math.sqrt(magic);
    dLat = (dLat * 180.0) / ((a * (1 - ee)) / (magic * sqrtMagic) * math.pi);
    dLng = (dLng * 180.0) / (a / sqrtMagic * math.cos(radLat) * math.pi);
    return (lat + dLat, lng + dLng);
  }

  static double _transformLat(double x, double y) {
    var ret =
        -100.0 +
        2.0 * x +
        3.0 * y +
        0.2 * y * y +
        0.1 * x * y +
        0.2 * math.sqrt(x.abs());
    ret +=
        (20.0 * math.sin(6.0 * x * math.pi) +
            20.0 * math.sin(2.0 * x * math.pi)) *
        2.0 /
        3.0;
    ret +=
        (20.0 * math.sin(y * math.pi) + 40.0 * math.sin(y / 3.0 * math.pi)) *
        2.0 /
        3.0;
    ret +=
        (160.0 * math.sin(y / 12.0 * math.pi) +
            320.0 * math.sin(y * math.pi / 30.0)) *
        2.0 /
        3.0;
    return ret;
  }

  static double _transformLng(double x, double y) {
    var ret =
        300.0 +
        x +
        2.0 * y +
        0.1 * x * x +
        0.1 * x * y +
        0.1 * math.sqrt(x.abs());
    ret +=
        (20.0 * math.sin(6.0 * x * math.pi) +
            20.0 * math.sin(2.0 * x * math.pi)) *
        2.0 /
        3.0;
    ret +=
        (20.0 * math.sin(x * math.pi) + 40.0 * math.sin(x / 3.0 * math.pi)) *
        2.0 /
        3.0;
    ret +=
        (150.0 * math.sin(x / 12.0 * math.pi) +
            300.0 * math.sin(x / 30.0 * math.pi)) *
        2.0 /
        3.0;
    return ret;
  }
}
