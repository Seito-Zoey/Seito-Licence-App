import 'package:equatable/equatable.dart';

/// 设备定位（WGS-84）。accuracyM 用于「定位精度不足」提示。
class DevicePosition extends Equatable {
  const DevicePosition({
    required this.lat,
    required this.lng,
    required this.accuracyM,
  });

  final double lat;
  final double lng;
  final double accuracyM;

  @override
  List<Object?> get props => [lat, lng, accuracyM];
}
