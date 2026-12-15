import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/shop/data/repositories/api_shop_repository.dart';
import 'package:seito_licence_app/shared/network/api_client.dart';

class _FakeApi extends ApiClient {
  _FakeApi() : super(tokenProvider: () async => null);

  Map<String, dynamic>? lastQuery;
  String? lastPath;

  @override
  Future<Object?> get(String path, {Map<String, dynamic>? query}) async {
    lastPath = path;
    lastQuery = query;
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
    final repo = ApiShopRepository(api);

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
    await ApiShopRepository(api).searchParts('   ');

    expect(api.lastQuery, {'sort': 'min_stock_desc'});
  });

  test('未实现的硬件/记录接口抛 UnsupportedError', () {
    final repo = ApiShopRepository(_FakeApi());

    expect(() => repo.fetchShopHardware('C001'), throwsUnsupportedError);
  });
}
