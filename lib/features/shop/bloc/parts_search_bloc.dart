import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:stream_transform/stream_transform.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../domain/entities/part.dart';
import '../domain/repositories/shop_repository.dart';

// ── Events ──────────────────────────────────────────────
sealed class PartsSearchEvent extends Equatable {
  const PartsSearchEvent();
  @override
  List<Object?> get props => const [];
}

/// 首次进入页面：立即加载全部（不走 debounce）。
final class PartsSearchStarted extends PartsSearchEvent {
  const PartsSearchStarted();
}

/// 输入框防抖搜索。
final class PartsQueryChanged extends PartsSearchEvent {
  const PartsQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

// ── States ──────────────────────────────────────────────
sealed class PartsSearchState extends Equatable {
  const PartsSearchState();
  @override
  List<Object?> get props => const [];
}

final class PartsSearchIdle extends PartsSearchState {
  const PartsSearchIdle();
}

final class PartsSearchInProgress extends PartsSearchState {
  const PartsSearchInProgress();
}

final class PartsSearchSuccess extends PartsSearchState {
  const PartsSearchSuccess(this.parts);

  final List<Part> parts;

  @override
  List<Object?> get props => [parts];
}

final class PartsSearchFailure extends PartsSearchState {
  const PartsSearchFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

EventTransformer<E> _debounceRestartable<E>() {
  return (events, mapper) =>
      events.debounce(const Duration(milliseconds: 300)).switchMap(mapper);
}

// ── Bloc ────────────────────────────────────────────────
/// P10：防抖 + restartable 搜索；结果按最少存量升序（仓库保证）。
class PartsSearchBloc extends Bloc<PartsSearchEvent, PartsSearchState> {
  PartsSearchBloc({
    required ShopRepository shopRepository,
    this.modelCode,
    AppLogger? logger,
  }) : _repo = shopRepository,
       _logger = logger ?? const DevAppLogger(),
       super(const PartsSearchIdle()) {
    on<PartsSearchStarted>(_onStarted);
    on<PartsQueryChanged>(_onQuery, transformer: _debounceRestartable());
  }

  final ShopRepository _repo;
  final AppLogger _logger;

  /// 非空 → 限定某型号合用零件（P07 硬件卡「合用零件」入口）
  final String? modelCode;

  Future<void> _onStarted(
    PartsSearchStarted event,
    Emitter<PartsSearchState> emit,
  ) async {
    emit(const PartsSearchInProgress());
    try {
      final parts = await _repo.searchParts('', modelCode: modelCode);
      emit(PartsSearchSuccess(parts));
    } catch (e, st) {
      _logger.error('shop.parts_search_failed', {}, e, st);
      emit(const PartsSearchFailure(Failure(FailureCode.network)));
    }
  }

  Future<void> _onQuery(
    PartsQueryChanged event,
    Emitter<PartsSearchState> emit,
  ) async {
    // 空查询表示「显示全部」，仓库会带 sort 请求全部零件
    emit(const PartsSearchInProgress());
    try {
      final parts = await _repo.searchParts(
        event.query,
        modelCode: modelCode,
      );
      emit(PartsSearchSuccess(parts));
    } catch (e, st) {
      _logger.error('shop.parts_search_failed', {}, e, st);
      emit(const PartsSearchFailure(Failure(FailureCode.network)));
    }
  }
}
