import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../domain/entities/repair_record.dart';
import '../domain/repositories/shop_repository.dart';

sealed class RecordDetailState extends Equatable {
  const RecordDetailState();
  @override
  List<Object?> get props => const [];
}

final class RecordDetailLoading extends RecordDetailState {
  const RecordDetailLoading();
}

final class RecordDetailReady extends RecordDetailState {
  const RecordDetailReady(this.record);

  final RepairRecord record;

  @override
  List<Object?> get props => [record];
}

final class RecordDetailNotFound extends RecordDetailState {
  const RecordDetailNotFound();
}

final class RecordDetailFailure extends RecordDetailState {
  const RecordDetailFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

/// P09 唯读详情：纯读取用 Cubit 即可（无服务端写、无状态机流转）。
class RecordDetailCubit extends Cubit<RecordDetailState> {
  RecordDetailCubit({
    required ShopRepository shopRepository,
    required String recordId,
    AppLogger? logger,
  }) : _repo = shopRepository,
       _logger = logger ?? const DevAppLogger(),
       super(const RecordDetailLoading()) {
    _load(recordId);
  }

  final ShopRepository _repo;
  final AppLogger _logger;

  Future<void> _load(String recordId) async {
    try {
      final record = await _repo.fetchRecordDetail(recordId);
      emit(
        record == null
            ? const RecordDetailNotFound()
            : RecordDetailReady(record),
      );
    } catch (e, st) {
      _logger.error('shop.record_load_failed', {'recordId': recordId}, e, st);
      emit(const RecordDetailFailure(Failure(FailureCode.network)));
    }
  }
}
