// MOCK DATA — 演示用假实现，接入真实接口时替换为 HttpShopRepository。
import '../../domain/entities/hardware.dart';
import '../../domain/entities/part.dart';
import '../../domain/entities/repair_record.dart';
import '../../domain/repositories/shop_repository.dart';

/// MOCK：按 PRD 示例覆盖三种硬件、SR/RM 记录、零件搜索结果。
@Deprecated('MOCK 实现：接入真实后端后删除（USE_FAKE_DATA=false 时改用 Api 实现）')
class FakeShopRepository implements ShopRepository {
  static const _delay = Duration(milliseconds: 300);

  static final _hardware = <ShopHardware>[
    const ShopHardware(
      hardwareId: 'HW1',
      name: '輕觸螢幕X',
      modelNo: 'FEC PP-9755W 15.6-inch Terminal',
      sn: 'PP975500W003260043',
      ownership: HardwareOwnership.customer,
      warrantyScope: WarrantyScope.partsAndLabour,
    ),
    const ShopHardware(
      hardwareId: 'HW2',
      name: '桌面打印機',
      modelNo: 'EPSON TM-T88VI',
      sn: 'XD7R005035',
      ownership: HardwareOwnership.customer,
      warrantyScope: WarrantyScope.labourOnly,
    ),
    const ShopHardware(
      hardwareId: 'HW3',
      name: '廚房打印機',
      modelNo: 'EPSON TM-U220B',
      sn: 'KX9A112077',
      ownership: HardwareOwnership.seito,
      warrantyScope: WarrantyScope.partsAndLabour,
    ),
    const ShopHardware(
      hardwareId: 'HW4',
      name: '客戶顯示屏',
      modelNo: 'FEC PD-2608UE',
      sn: 'PD2608000018',
      ownership: HardwareOwnership.customer,
      warrantyScope: WarrantyScope.labourOnly,
    ),
  ];

  static List<RepairRecord> _records() {
    final now = DateTime.now();
    return [
      RepairRecord(
        recordId: 'R1',
        recordNo: 'SR300005',
        repairAt: now.subtract(const Duration(days: 6)),
        summary: '更換打印頭並清潔滾軸',
        hardwareName: '桌面打印機',
        modelNo: 'EPSON TM-T88VI',
        sn: 'XD7R005035',
        problem: '打印模糊',
        problemSet: '打印模組',
        problemCause: '打印頭老化',
        solution: '更換打印頭',
        remark: '建議半年後再檢查',
      ),
      RepairRecord(
        recordId: 'R2',
        recordNo: 'SR299881',
        repairAt: now.subtract(const Duration(days: 21)),
        summary: '滾軸卡紙清理',
        hardwareName: '桌面打印機',
        modelNo: 'EPSON TM-T88VI',
        sn: 'XD7R005035',
        problem: '卡紙',
        problemSet: '走紙通道',
        problemCause: '紙屑堆積',
        solution: '清理並潤滑滾軸',
        remark: null,
      ),
      RepairRecord(
        recordId: 'R3',
        recordNo: 'SR299540',
        repairAt: now.subtract(const Duration(days: 45)),
        summary: '切刀不動作',
        hardwareName: '桌面打印機',
        modelNo: 'EPSON TM-T88VI',
        sn: 'XD7R005035',
        problem: '切刀不動作',
        problemSet: '切刀模組',
        problemCause: '切刀磨損',
        solution: '更換切刀',
        remark: null,
      ),
      RepairRecord(
        recordId: 'R4',
        recordNo: 'SR299120',
        repairAt: now.subtract(const Duration(days: 80)),
        summary: '開機無反應，電源板故障',
        hardwareName: '桌面打印機',
        modelNo: 'EPSON TM-T88VI',
        sn: 'XD7R005035',
        problem: '不通電',
        problemSet: '電源',
        problemCause: '電源板燒毀',
        solution: '更換電源板',
        remark: null,
      ),
      RepairRecord(
        recordId: 'R5',
        recordNo: 'SR298700',
        repairAt: now.subtract(const Duration(days: 120)),
        summary: '定期保養檢查',
        hardwareName: '桌面打印機',
        modelNo: 'EPSON TM-T88VI',
        sn: 'XD7R005035',
        problem: '定期保養',
        problemSet: '—',
        problemCause: '—',
        solution: '清潔保養',
        remark: null,
      ),
      // P11 店舖记录（SR/RM 混合，跨硬件）
      RepairRecord(
        recordId: 'R6',
        recordNo: 'SR300011',
        repairAt: now.subtract(const Duration(days: 2)),
        summary: '輕觸螢幕觸控失靈',
        hardwareName: '輕觸螢幕X',
        modelNo: 'FEC PP-9755W',
        sn: 'PP975500W003260043',
      ),
      RepairRecord(
        recordId: 'R7',
        recordNo: 'RM300002',
        repairAt: now.subtract(const Duration(days: 9)),
        summary: '新裝客戶顯示屏',
        hardwareName: '客戶顯示屏',
        modelNo: 'FEC PD-2608UE',
        sn: 'PD2608000018',
      ),
      RepairRecord(
        recordId: 'R8',
        recordNo: 'SR299976',
        repairAt: now.subtract(const Duration(days: 15)),
        summary: '廚房打印機斷線重接',
        hardwareName: '廚房打印機',
        modelNo: 'EPSON TM-U220B',
        sn: 'KX9A112077',
      ),
      RepairRecord(
        recordId: 'R9',
        recordNo: 'SR299800',
        repairAt: now.subtract(const Duration(days: 30)),
        summary: '更換主機電池',
        hardwareName: '輕觸螢幕X',
        modelNo: 'FEC PP-9755W',
        sn: 'PP975500W003260043',
      ),
      RepairRecord(
        recordId: 'R10',
        recordNo: 'RM299801',
        repairAt: now.subtract(const Duration(days: 31)),
        summary: '收銀櫃裝機',
        hardwareName: '收銀櫃',
      ),
      RepairRecord(
        recordId: 'R11',
        recordNo: 'SR299650',
        repairAt: now.subtract(const Duration(days: 50)),
        summary: '打印機除錯',
        hardwareName: '桌面打印機',
        modelNo: 'EPSON TM-T88VI',
        sn: 'XD7R005035',
      ),
      RepairRecord(
        recordId: 'R12',
        recordNo: 'SR299500',
        repairAt: now.subtract(const Duration(days: 65)),
        summary: '螢幕亮度異常',
        hardwareName: '輕觸螢幕X',
        modelNo: 'FEC PP-9755W',
        sn: 'PP975500W003260043',
      ),
      RepairRecord(
        recordId: 'R13',
        recordNo: 'SR299320',
        repairAt: now.subtract(const Duration(days: 90)),
        summary: '更換掃描槍',
        hardwareName: '掃描槍',
      ),
      RepairRecord(
        recordId: 'R14',
        recordNo: 'SR299100',
        repairAt: now.subtract(const Duration(days: 110)),
        summary: '系統重裝',
        hardwareName: '輕觸螢幕X',
        modelNo: 'FEC PP-9755W',
        sn: 'PP975500W003260043',
      ),
      RepairRecord(
        recordId: 'R15',
        recordNo: 'RM299050',
        repairAt: now.subtract(const Duration(days: 118)),
        summary: '廚房打印機裝機',
        hardwareName: '廚房打印機',
        modelNo: 'EPSON TM-U220B',
        sn: 'KX9A112077',
      ),
    ];
  }

  static final _parts = <Part>[
    const Part(
      partNo: 'PART-001',
      nameZh: '打印頭',
      nameEn: 'Print Head',
      minStock: 2,
      price: 680,
    ),
    const Part(
      partNo: 'PART-002',
      nameZh: '滾軸',
      nameEn: 'Roller',
      minStock: 5,
      price: 120,
    ),
    const Part(
      partNo: 'PART-003',
      nameZh: '切刀組件',
      nameEn: 'Cutter Assembly',
      minStock: 1,
      price: 450,
    ),
    const Part(
      partNo: 'PART-004',
      nameZh: '電源板',
      nameEn: 'Power Board',
      minStock: 3,
      price: 380,
    ),
    const Part(
      partNo: 'PART-005',
      nameZh: '觸控面板',
      nameEn: 'Touch Panel',
      minStock: 4,
      price: 1250,
    ),
    const Part(
      partNo: 'PART-006',
      nameZh: '打印機排線',
      nameEn: 'Printer Ribbon Cable',
      minStock: 8,
      price: 60,
    ),
  ];

  @override
  Future<List<ShopHardware>> fetchShopHardware(String shopCode) async {
    await Future<void>.delayed(_delay);
    return _hardware;
  }

  @override
  Future<List<RepairRecord>> fetchRecordsBySn(String sn) async {
    await Future<void>.delayed(_delay);
    final matched = _records().where((r) => r.sn == sn).toList()
      ..sort((a, b) => b.repairAt.compareTo(a.repairAt));
    return matched.take(5).toList();
  }

  @override
  Future<List<RepairRecord>> fetchShopRecords(String shopCode) async {
    await Future<void>.delayed(_delay);
    final all = _records()..sort((a, b) => b.repairAt.compareTo(a.repairAt));
    return all.take(10).toList();
  }

  @override
  Future<RepairRecord?> fetchRecordDetail(String recordId) async {
    await Future<void>.delayed(_delay);
    for (final r in _records()) {
      if (r.recordId == recordId) return r;
    }
    return null;
  }

  @override
  Future<List<Part>> searchParts(String query) async {
    await Future<void>.delayed(_delay);
    final q = query.trim().toLowerCase();
    final matched = q.isEmpty
        ? _parts
        : _parts
              .where(
                (p) =>
                    p.nameZh.contains(q) ||
                    p.nameEn.toLowerCase().contains(q) ||
                    p.partNo.toLowerCase().contains(q),
              )
              .toList();
    // P10：默认按 Licence「最少存量」从小到大
    matched.sort((a, b) => a.minStock.compareTo(b.minStock));
    return matched;
  }
}
