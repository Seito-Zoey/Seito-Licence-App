import 'package:equatable/equatable.dart';

/// 特别费用类别（P12）：保養客戶費用/保養時間費用/運輸用/保養時間費用/運輸費/雜費。
enum FeeCategory { maClient, maTime, transport, misc }

class SpecialFee extends Equatable {
  const SpecialFee({
    required this.feeId,
    required this.category,
    required this.amount,
  });

  final String feeId;
  final FeeCategory category;

  /// 金额（HKD）。
  final double amount;

  @override
  List<Object?> get props => [feeId];
}
