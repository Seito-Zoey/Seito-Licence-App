import 'package:equatable/equatable.dart';

/// 门店坐标（GET /shops/{shopCode}/location，guide §7.2.1）。
/// 服务端按门店地址 geocode 并缓存；lat/lng 为 null = 门店无地址或 geocode 失败。
/// 数据层已把 GCJ-02 归一回 WGS-84，上层直接进围栏/距离计算。
class ShopLocation extends Equatable {
  const ShopLocation({this.lat, this.lng, this.accuracy, this.coordSystem});

  /// WGS-84 坐标；门店无地址 / geocode 失败时为 null
  final double? lat;
  final double? lng;

  /// 高德 geocode level（门址 / 兴趣点 / 道路…），仅日志参考
  final String? accuracy;

  /// 服务端声明的坐标系（原始值透传，仅日志排查坐标偏移用）
  final String? coordSystem;

  bool get hasCoords => lat != null && lng != null;

  @override
  List<Object?> get props => [lat, lng, accuracy, coordSystem];
}
