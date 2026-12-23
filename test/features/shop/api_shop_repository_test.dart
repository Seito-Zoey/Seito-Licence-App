import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/shop/data/repositories/api_shop_repository.dart';
import 'package:seito_licence_app/features/shop/data/stores/in_memory_completed_records_store.dart';
import 'package:seito_licence_app/features/shop/domain/entities/hardware.dart';
import 'package:seito_licence_app/features/shop/domain/entities/repair_record.dart';
import 'package:seito_licence_app/shared/error/failure.dart';
import 'package:seito_licence_app/shared/network/api_client.dart';
import 'package:seito_licence_app/shared/network/api_exception.dart';

class _FakeApi extends ApiClient {
  _FakeApi({this.hardwarePayload, this.snPayload, this.snError})
    : super(tokenProvider: () async => null);

  final Map<String, dynamic>? hardwarePayload;
  Map<String, dynamic>? snPayload;
  final ApiException? snError;

  Map<String, dynamic>? lastQuery;
  String? lastPath;

  @override
  Future<Object?> get(String path, {Map<String, dynamic>? query}) async {
    lastPath = path;
    lastQuery = query;
    if (path.startsWith('/hardware/')) {
      if (snError != null) throw snError!;
      return snPayload ?? {'records': []};
    }
    if (path.endsWith('/records')) {
      if (snError != null) throw snError!;
      return snPayload ?? {'records': []};
    }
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

  test('modelCode 限定 → /parts 带 modelCode 参数（/models/{code}/parts 已删）', () async {
    final api = _FakeApi();
    final parts = await ApiShopRepository(
      api,
      InMemoryCompletedRecordsStore(),
    ).searchParts('head', modelCode: 'PP-9755W');

    expect(api.lastPath, '/parts');
    expect(api.lastQuery, {
      'kw': 'head',
      'modelCode': 'PP-9755W',
      'sort': 'min_stock_desc',
    });
    expect(parts.single.partNo, 'PART-001');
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

  test('fetchShopRecords 远端 + 本地合并，本地提交记录排前', () async {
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
    final api = _FakeApi(
      snPayload: {
        'records': [
          {
            'srNo': 'SR240622',
            'type': 'SR',
            'repairedAt': '2025-05-13T09:36:56.572Z',
            'problem': 'Printing fuzzy',
          },
        ],
      },
    );
    final repo = ApiShopRepository(api, store);

    final records = await repo.fetchShopRecords('SH001');

    expect(api.lastPath, '/shops/SH001/records');
    expect(api.lastQuery, {'limit': '50'});
    expect(records.map((r) => r.recordId), ['r1', 'SR240622']);
    expect((await repo.fetchShopRecords('OTHER')).single.recordId, 'SR240622');
    expect(await repo.fetchRecordDetail('r1'), isNotNull);
    // 远端记录进缓存，详情零请求
    expect((await repo.fetchRecordDetail('SR240622'))?.recordNo, 'SR240622');
  });

  test('fetchRecordsBySn 调 /hardware/by-sn/{sn} 并映射记录字段', () async {
    final api = _FakeApi(
      snPayload: {
        'id': 'DEV-01',
        'sn': 'SN1',
        'records': [
          {
            'srNo': 'SR300001',
            'sn': 'SN1',
            'type': 'SR',
            'repairedAt': '2026-12-10T03:20:00.000Z',
            'jobId': 'J2026-90001',
            'jobNo': '2612-90001',
            'staffId': '1000001',
            'problem': '收銀機無法開機',
            'problemSet': '電源模組',
            'problemCause': '電源板老化',
            'solution': '更換電源板並測試',
            'remark': '已恢復正常',
          },
        ],
      },
    );
    final repo = ApiShopRepository(api, InMemoryCompletedRecordsStore());

    final records = await repo.fetchRecordsBySn('SN1');

    expect(api.lastPath, '/hardware/SN1');
    final r = records.single;
    expect(r.recordId, 'SR300001');
    expect(r.recordNo, 'SR300001');
    expect(r.summary, '收銀機無法開機');
    expect(r.sn, 'SN1');
    // P09 五个唯读栏位来自同一份响应
    expect(r.problemSet, '電源模組');
    expect(r.problemCause, '電源板老化');
    expect(r.solution, '更換電源板並測試');
    expect(r.remark, '已恢復正常');
  });

  test('by-sn 结果缓存供 fetchRecordDetail 复用，不再请求', () async {
    final api = _FakeApi(
      snPayload: {
        'records': [
          {'srNo': 'SR300001', 'sn': 'SN1', 'repairedAt': '2026-12-10T03:20:00.000Z', 'problem': 'p'},
        ],
      },
    );
    final repo = ApiShopRepository(api, InMemoryCompletedRecordsStore());
    await repo.fetchRecordsBySn('SN1');
    api.snPayload = null;

    expect((await repo.fetchRecordDetail('SR300001'))?.recordNo, 'SR300001');
  });

  test('404101（SN 不存在）归一为空列表', () async {
    final repo = ApiShopRepository(
      _FakeApi(snError: const ApiException(Failure(FailureCode.notFound))),
      InMemoryCompletedRecordsStore(),
    );

    expect(await repo.fetchRecordsBySn('NOPE'), isEmpty);
  });

  test('本地已提交记录排在远端记录之前', () async {
    final store = InMemoryCompletedRecordsStore();
    store.addAll('SH001', [
      RepairRecord(
        recordId: 'local-1',
        recordNo: 'SR-2612-01006',
        repairAt: DateTime(2026, 12, 17),
        summary: 's',
        sn: 'SN1',
      ),
    ]);
    final repo = ApiShopRepository(
      _FakeApi(
        snPayload: {
          'records': [
            {'srNo': 'SR300001', 'sn': 'SN1', 'repairedAt': '2026-12-10T03:20:00.000Z'},
          ],
        },
      ),
      store,
    );

    final records = await repo.fetchRecordsBySn('SN1');

    expect(records.map((r) => r.recordId), ['local-1', 'SR300001']);
  });
}
