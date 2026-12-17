import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/network/api_exception.dart';
import '../domain/entities/repair_sheet.dart';
import '../domain/repositories/orders_repository.dart';

sealed class OrdersState extends Equatable {
  const OrdersState();
  @override
  List<Object?> get props => const [];
}

final class OrdersLoading extends OrdersState {
  const OrdersLoading();
}

final class OrdersReady extends OrdersState {
  const OrdersReady(this.sheets);
  final List<RepairSheet> sheets;
  @override
  List<Object?> get props => [sheets];
}

final class OrdersFailure extends OrdersState {
  const OrdersFailure(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure];
}

/// P25：最近 10 张维修单。
class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit({required OrdersRepository repository})
    : _repo = repository,
      super(const OrdersLoading());

  final OrdersRepository _repo;

  Future<void> load() async {
    emit(const OrdersLoading());
    try {
      emit(OrdersReady(await _repo.fetchRecentSheets()));
    } catch (e) {
      emit(OrdersFailure(_failureOf(e)));
    }
  }

  /// ApiException 透传业务码，其余兜底 unknown（与 today_jobs/job_detail 同款）。
  Failure _failureOf(Object error) =>
      error is ApiException ? error.failure : const Failure(FailureCode.unknown);
}
