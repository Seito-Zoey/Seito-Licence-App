import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../domain/entities/repair_record.dart';
import '../domain/repositories/shop_repository.dart';

// ── Events ──────────────────────────────────────────────
sealed class ShopRecordsEvent extends Equatable {
  const ShopRecordsEvent();
  @override
  List<Object?> get props => const [];
}

final class ShopRecordsStarted extends ShopRecordsEvent {
  const ShopRecordsStarted();
}

/// P11 顶部「維修/裝機」tab 切换。
final class ShopRecordsTabChanged extends ShopRecordsEvent {
  const ShopRecordsTabChanged(this.type);

  final RecordType type;

  @override
  List<Object?> get props => [type];
}

// ── States ──────────────────────────────────────────────
sealed class ShopRecordsState extends Equatable {
  const ShopRecordsState();
  @override
  List<Object?> get props => const [];
}

final class ShopRecordsLoading extends ShopRecordsState {
  const ShopRecordsLoading();
}

final class ShopRecordsReady extends ShopRecordsState {
  const ShopRecordsReady({required this.records, required this.activeTab});

  /// 当前 tab 过滤后的记录。
  final List<RepairRecord> records;
  final RecordType activeTab;

  @override
  List<Object?> get props => [records, activeTab];
}

final class ShopRecordsFailure extends ShopRecordsState {
  const ShopRecordsFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

// ── Bloc ────────────────────────────────────────────────
/// P11：店舖最近 10 条记录 + 維修/裝機 tab 过滤。
class ShopRecordsBloc extends Bloc<ShopRecordsEvent, ShopRecordsState> {
  ShopRecordsBloc({
    required ShopRepository shopRepository,
    required String clientCode,
    AppLogger? logger,
  }) : _repo = shopRepository,
       _clientCode = clientCode,
       _logger = logger ?? const DevAppLogger(),
       super(const ShopRecordsLoading()) {
    on<ShopRecordsStarted>(_onStarted);
    on<ShopRecordsTabChanged>(_onTabChanged);
  }

  final ShopRepository _repo;
  final String _clientCode;
  final AppLogger _logger;

  List<RepairRecord> _all = const [];

  Future<void> _onStarted(
    ShopRecordsStarted event,
    Emitter<ShopRecordsState> emit,
  ) async {
    emit(const ShopRecordsLoading());
    try {
      _all = await _repo.fetchShopRecords(_clientCode);
      emit(
        ShopRecordsReady(
          records: _filter(RecordType.repair),
          activeTab: RecordType.repair,
        ),
      );
    } catch (e, st) {
      _logger.error(
        'shop.records_load_failed',
        {'clientCode': _clientCode},
        e,
        st,
      );
      emit(const ShopRecordsFailure(Failure(FailureCode.network)));
    }
  }

  void _onTabChanged(
    ShopRecordsTabChanged event,
    Emitter<ShopRecordsState> emit,
  ) {
    emit(ShopRecordsReady(records: _filter(event.type), activeTab: event.type));
  }

  List<RepairRecord> _filter(RecordType type) =>
      _all.where((r) => r.type == type).toList();
}
