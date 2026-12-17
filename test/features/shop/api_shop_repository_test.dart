import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/shop/data/repositories/api_shop_repository.dart';
import 'package:seito_licence_app/features/shop/data/stores/in_memory_completed_records_store.dart';
import 'package:seito_licence_app/features/shop/domain/entities/hardware.dart';
import 'package:seito_licence_app/features/shop/domain/entities/repair_record.dart';
import 'package:seito_licence_app/shared/network/api_client.dart';

class _FakeApi extends ApiClient {
  _FakeApi({this.hardwarePayload}) : super(tokenProvider: () async => null);

  final Map<String, dynamic>? hardwarePayload;

  Map<String, dynamic>? lastQuery;
  String? lastPath;

  @override
  Future<Object?> get(String path, {Map<String, dynamic>? query}) async {
    lastPath = path;
    lastQuery = query;
    if (path.startsWith('/shops/')) {
      return hardwarePayload ?? {'hardware': []};
    }
    return {
      'parts': [
        {
          'code': 'PART-001',
          'nameZh': '打印頭',
          'nameEn': 'Print Head',
          'minStock': 8,
          'price': 680,
          'currency': 'HKD',
        },
      ],
    };
  }
}

void main() {
  test('searchParts 调用 /parts 并按最少存量降序，映射为 Part', () async {
    final api = _FakeApi();
    final repo = ApiShopRepository(api, InMemoryCompletedRecordsStore());

    final parts = await repo.searchParts('打印');

    expect(api.lastPath, '/parts');
    expect(api.lastQuery, {'kw': '打印', 'sort': 'min_stock_desc'});
    expect(parts.single.partNo, 'PART-001');
    expect(parts.single.nameEn, 'Print Head');
    expect(parts.single.minStock, 8);
    expect(parts.single.price, 680);
  });

  test('空关键字只带排序参数', () async {
    final api = _FakeApi();
    await ApiShopRepository(
      api,
      InMemoryCompletedRecordsStore(),
    ).searchParts('   ');

    expect(api.lastQuery, {'sort': 'min_stock_desc'});
  });

  test('fetchShopHardware 调 /shops/{code}/hardware 并映射 rich payload', () async {
    final api = _FakeApi(
      hardwarePayload: {
        'hardware': [
          {
            'id': 'DEV-01',
            'sn': 'PP975500W003260043',
            'model': {'code': 'PP-9755W', 'nameZh': '15.6 吋輕觸電腦'},
            'equipmentType': {'code': 'TOUCH_PC', 'nameZh': '輕觸電腦'},
            'equipmentStatus': 'SEITO_EQUIPMENT',
            'warrantyScope': 'PARTS_AND_LABOUR',
            'currentWarrantyScope': 'LABOUR_ONLY',
          },
        ],
      },
    );
    final repo = ApiShopRepository(api, InMemoryCompletedRecordsStore());

    final list = await repo.fetchShopHardware('SH001');

    expect(api.lastPath, '/shops/SH001/hardware');
    expect(api.lastQuery, {'limit': '100'});
    final hw = list.single;
    expect(hw.hardwareId, 'DEV-01');
    expect(hw.name, '輕觸電腦');
    expect(hw.modelNo, 'PP-9755W');
    expect(hw.sn, 'PP975500W003260043');
    expect(hw.ownership, HardwareOwnership.seito);
    // 续保现时值优先于原始值
    expect(hw.warrantyScope, WarrantyScope.labourOnly);
  });

  test('records 读本地提交缓存（服务端端点未实现）', () async {
    final store = InMemoryCompletedRecordsStore();
    store.addAll('SH001', [
      RepairRecord(
        recordId: 'r1',
        recordNo: 'SR-2612-01006',
        repairAt: DateTime(2026, 12, 16),
        summary: 's',
        sn: 'SN1',
      ),
    ]);
    final repo = ApiShopRepository(_FakeApi(), store);

    expect((await repo.fetchShopRecords('SH001')).single.recordId, 'r1');
    expect((await repo.fetchRecordsBySn('SN1')).single.recordId, 'r1');
    expect((await repo.fetchShopRecords('OTHER')), isEmpty);
    expect(await repo.fetchRecordDetail('r1'), isNotNull);
  });
}
