import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seito_licence_app/features/shop/bloc/parts_search_bloc.dart';
import 'package:seito_licence_app/features/shop/bloc/shop_hardware_bloc.dart';
import 'package:seito_licence_app/features/shop/bloc/shop_records_bloc.dart';
import 'package:seito_licence_app/features/shop/bloc/sn_search_bloc.dart';
import 'package:seito_licence_app/features/shop/domain/entities/hardware.dart';
import 'package:seito_licence_app/features/shop/domain/entities/part.dart';
import 'package:seito_licence_app/features/shop/domain/entities/repair_record.dart';
import 'package:seito_licence_app/features/shop/domain/repositories/shop_repository.dart';
import 'package:test/test.dart';

class _MockShopRepository extends Mock implements ShopRepository {}

const _hw = ShopHardware(
  hardwareId: 'HW1',
  name: '輕觸螢幕X',
  modelNo: 'FEC PP-9755W',
  sn: 'SN1',
  ownership: HardwareOwnership.customer,
  warrantyScope: WarrantyScope.partsAndLabour,
);

RepairRecord _record(String id, String no) => RepairRecord(
      recordId: id,
      recordNo: no,
      repairAt: DateTime(2026, 12, 14),
      summary: 'summary-$id',
    );

void main() {
  late _MockShopRepository repo;
  setUp(() => repo = _MockShopRepository());

  blocTest<ShopHardwareBloc, ShopHardwareState>(
    'loads shop hardware list',
    build: () {
      when(() => repo.fetchShopHardware('C1'))
          .thenAnswer((_) async => [_hw]);
      return ShopHardwareBloc(shopRepository: repo, shopCode: 'C1');
    },
    act: (bloc) => bloc.add(const ShopHardwareStarted()),
    expect: () => [
      isA<ShopHardwareLoading>(),
      isA<ShopHardwareReady>()
          .having((s) => s.hardware.single.hardwareId, 'id', 'HW1'),
    ],
  );

  blocTest<SnSearchBloc, SnSearchState>(
    'sn with records → success',
    build: () {
      when(() => repo.fetchRecordsBySn('SN1', limit: any(named: 'limit')))
          .thenAnswer((_) async => [_record('R1', 'SR300005')]);
      return SnSearchBloc(shopRepository: repo);
    },
    act: (bloc) => bloc.add(const SnSearchSubmitted(' SN1 ')),
    expect: () => [
      isA<SnSearchInProgress>(),
      isA<SnSearchSuccess>()
          .having((s) => s.records.single.recordNo, 'no', 'SR300005'),
    ],
  );

  blocTest<SnSearchBloc, SnSearchState>(
    'sn without records → notFound',
    build: () {
      when(() => repo.fetchRecordsBySn('XXX', limit: any(named: 'limit')))
          .thenAnswer((_) async => []);
      return SnSearchBloc(shopRepository: repo);
    },
    act: (bloc) => bloc.add(const SnSearchSubmitted('XXX')),
    expect: () => [isA<SnSearchInProgress>(), isA<SnSearchNotFound>()],
  );

  blocTest<ShopRecordsBloc, ShopRecordsState>(
    'tab switch filters SR vs RM records',
    build: () {
      when(() => repo.fetchShopRecords('C1')).thenAnswer((_) async => [
            _record('R1', 'SR300005'),
            _record('R2', 'RM300001'),
            _record('R3', 'SR300006'),
          ]);
      return ShopRecordsBloc(shopRepository: repo, shopCode: 'C1');
    },
    act: (bloc) async {
      bloc.add(const ShopRecordsStarted());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const ShopRecordsTabChanged(RecordType.remote));
    },
    expect: () => [
      isA<ShopRecordsLoading>(),
      isA<ShopRecordsReady>()
          .having((s) => s.records.length, 'repair', 2)
          .having((s) => s.activeTab, 'tab', RecordType.field),
      isA<ShopRecordsReady>()
          .having((s) => s.records.single.recordNo, 'no', 'RM300001')
          .having((s) => s.activeTab, 'tab', RecordType.remote),
    ],
  );

  blocTest<PartsSearchBloc, PartsSearchState>(
    'query returns parts sorted by minStock asc',
    build: () {
      when(() => repo.searchParts('head', modelCode: any(named: 'modelCode')))
          .thenAnswer((_) async => [
            const Part(
                partNo: 'P2',
                nameZh: 'x',
                nameEn: 'head2',
                minStock: 1,
                price: 10),
            const Part(
                partNo: 'P1',
                nameZh: 'x',
                nameEn: 'head1',
                minStock: 5,
                price: 20),
          ]);
      return PartsSearchBloc(shopRepository: repo);
    },
    act: (bloc) => bloc.add(const PartsQueryChanged('head')),
    wait: const Duration(milliseconds: 500),
    expect: () => [
      isA<PartsSearchInProgress>(),
      isA<PartsSearchSuccess>()
          .having((s) => s.parts.first.partNo, 'first', 'P2'),
    ],
  );

  blocTest<PartsSearchBloc, PartsSearchState>(
    'Started 立即加载全部（不走 debounce）',
    build: () {
      when(() => repo.searchParts(any(), modelCode: any(named: 'modelCode')))
          .thenAnswer((_) async => const <Part>[]);
      return PartsSearchBloc(shopRepository: repo);
    },
    act: (bloc) => bloc.add(const PartsSearchStarted()),
    wait: const Duration(milliseconds: 50),
    expect: () => [isA<PartsSearchInProgress>(), isA<PartsSearchSuccess>()],
    verify: (_) => verify(
      () => repo.searchParts('', modelCode: any(named: 'modelCode')),
    ).called(1),
  );

  blocTest<PartsSearchBloc, PartsSearchState>(
    'empty query loads all parts instead of going idle',
    build: () {
      when(() => repo.searchParts(any(), modelCode: any(named: 'modelCode')))
          .thenAnswer((_) async => const <Part>[]);
      return PartsSearchBloc(shopRepository: repo);
    },
    act: (bloc) => bloc.add(const PartsQueryChanged('   ')),
    wait: const Duration(milliseconds: 500),
    expect: () => [isA<PartsSearchInProgress>(), isA<PartsSearchSuccess>()],
    verify: (_) => verify(
      () => repo.searchParts(any(), modelCode: any(named: 'modelCode')),
    ).called(1),
  );

  blocTest<PartsSearchBloc, PartsSearchState>(
    'modelCode 限定 → 仓库收到同一型号过滤参数',
    build: () {
      when(() => repo.searchParts(any(), modelCode: 'PP-9755W'))
          .thenAnswer((_) async => const <Part>[]);
      return PartsSearchBloc(shopRepository: repo, modelCode: 'PP-9755W');
    },
    act: (bloc) => bloc.add(const PartsQueryChanged('head')),
    wait: const Duration(milliseconds: 500),
    expect: () => [isA<PartsSearchInProgress>(), isA<PartsSearchSuccess>()],
    verify: (_) => verify(
      () => repo.searchParts('head', modelCode: 'PP-9755W'),
    ).called(1),
  );
}
