import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../domain/entities/repair_record.dart';
import '../domain/repositories/shop_repository.dart';

// ── Events ──────────────────────────────────────────────
sealed class SnSearchEvent extends Equatable {
  const SnSearchEvent();
  @override
  List<Object?> get props => const [];
}

/// 扫码结果或手动输入提交。
final class SnSearchSubmitted extends SnSearchEvent {
  const SnSearchSubmitted(this.sn);

  final String sn;

  @override
  List<Object?> get props => [sn];
}

// ── States ──────────────────────────────────────────────
sealed class SnSearchState extends Equatable {
  const SnSearchState();
  @override
  List<Object?> get props => const [];
}

/// 初始：等待扫码/输入。
final class SnSearchIdle extends SnSearchState {
  const SnSearchIdle();
}

final class SnSearchInProgress extends SnSearchState {
  const SnSearchInProgress();
}

final class SnSearchSuccess extends SnSearchState {
  const SnSearchSuccess({required this.sn, required this.records});

  final String sn;
  final List<RepairRecord> records;

  @override
  List<Object?> get props => [sn, records];
}

final class SnSearchNotFound extends SnSearchState {
  const SnSearchNotFound(this.sn);

  final String sn;

  @override
  List<Object?> get props => [sn];
}

final class SnSearchFailure extends SnSearchState {
  const SnSearchFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

// ── Bloc ────────────────────────────────────────────────
/// P08：SN → 最近 5 条维修记录。restartable 覆盖上一次未完成的查询。
class SnSearchBloc extends Bloc<SnSearchEvent, SnSearchState> {
  SnSearchBloc({required ShopRepository shopRepository, AppLogger? logger})
    : _repo = shopRepository,
      _logger = logger ?? const DevAppLogger(),
      super(const SnSearchIdle()) {
    on<SnSearchSubmitted>(_onSubmitted, transformer: restartable());
  }

  final ShopRepository _repo;
  final AppLogger _logger;

  Future<void> _onSubmitted(
    SnSearchSubmitted event,
    Emitter<SnSearchState> emit,
  ) async {
    final sn = event.sn.trim();
    if (sn.isEmpty) return;
    emit(const SnSearchInProgress());
    try {
      final records = await _repo.fetchRecordsBySn(sn);
      if (records.isEmpty) {
        emit(SnSearchNotFound(sn));
      } else {
        emit(SnSearchSuccess(sn: sn, records: records));
      }
    } catch (e, st) {
      _logger.error('shop.sn_search_failed', {'sn': sn}, e, st);
      emit(const SnSearchFailure(Failure(FailureCode.network)));
    }
  }
}
