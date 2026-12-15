import 'package:equatable/equatable.dart';

/// 零件（P10）：中英名称 + 零件号 + 最少存量 + 售價。
class Part extends Equatable {
  const Part({
    required this.partNo,
    required this.nameZh,
    required this.nameEn,
    required this.minStock,
    required this.price,
  });

  final String partNo; // PART-001
  final String nameZh; // 打印頭
  final String nameEn; // Print Head

  /// 最少存量（Licence 库存下限）：P10 结果按它升序。
  final int minStock;
  final double price; // 售價 $680

  @override
  List<Object?> get props => [partNo];
}
