// MOCK DATA — 演示用假实现，接入 ApiOrdersRepository 后删除。
import '../../../repair/domain/entities/special_fee.dart';
import '../../domain/entities/repair_sheet.dart';
import '../../domain/repositories/orders_repository.dart';

/// MOCK：10 张 SR 种子单（SR300011 由新至旧递减）。
@Deprecated('MOCK 实现：接入真实后端后删除')
class FakeOrdersRepository implements OrdersRepository {
  @override
  Future<List<RepairSheet>> fetchRecentSheets({int limit = 10}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final now = DateTime.now();
    const clients = ['稻香集團', '太興飲食', '譚仔雲南米線', '美心食品'];
    return [
      for (var i = 0; i < limit; i++)
        RepairSheet(
          sheetNo: 'SR${300011 - i}',
          clientName: clients[i % clients.length],
          repairDate: now.subtract(Duration(days: i)),
          arrivedAt: DateTime(now.year, now.month, now.day - i, 10, 20),
          leftAt: DateTime(now.year, now.month, now.day - i, 11, 45),
          staffName: '阿明',
          signeeName: '陳先生',
          signeeRole: '店長',
          hardwares: const [
            SheetHardware(
              modelNo: 'PP-9755W',
              sn: 'XD7R005035',
              name: '15.6 吋輕觸電腦',
              problem: '屏幕無顯示',
              problemSet: '顯示異常',
              problemCause: '屏幕排線鬆脫',
              solution: '重插排線並更換',
              remark: '已復常',
            ),
          ],
          fees: const [
            SpecialFee(
              feeId: 'fee-1',
              category: FeeCategory.transport,
              amount: 1000,
            ),
          ],
        ),
    ];
  }
}
