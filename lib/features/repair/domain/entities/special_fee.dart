import 'package:equatable/equatable.dart';

/// 特别费用类别（P12）：非保養客戶費用/非保養時間費用/運輸費/借機費/其他。
enum FeeCategory { maClient, maTime, transport, loan, misc }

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
