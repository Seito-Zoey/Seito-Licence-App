import 'package:equatable/equatable.dart';

/// 设备归属（P14 借机流用到 seito）。
enum HardwareOwnership { customer, seito }

/// 保養範圍（P07 卡片右上角標籤）。
enum WarrantyScope { partsAndLabour, labourOnly }

/// 店舖登记硬件（P07 卡片）。
class ShopHardware extends Equatable {
  const ShopHardware({
    required this.hardwareId,
    required this.name,
    required this.modelNo,
    required this.sn,
    required this.ownership,
    required this.warrantyScope,
  });

  final String hardwareId;
  final String name; // 輕觸螢幕X / 桌面打印機 / 廚房打印機
  final String modelNo; // FEC PP-9755W 15.6-inch Terminal
  final String sn; // SN: PP975500W003260043
  final HardwareOwnership ownership;
  final WarrantyScope warrantyScope;

  @override
  List<Object?> get props => [hardwareId];
}
