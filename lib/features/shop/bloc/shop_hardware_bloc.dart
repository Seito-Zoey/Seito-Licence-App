import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../domain/entities/hardware.dart';
import '../domain/repositories/shop_repository.dart';

// ── Events ──────────────────────────────────────────────
sealed class ShopHardwareEvent extends Equatable {
  const ShopHardwareEvent();
  @override
  List<Object?> get props => const [];
}

final class ShopHardwareStarted extends ShopHardwareEvent {
  const ShopHardwareStarted();
}

// ── States ──────────────────────────────────────────────
sealed class ShopHardwareState extends Equatable {
  const ShopHardwareState();
  @override
  List<Object?> get props => const [];
}

final class ShopHardwareLoading extends ShopHardwareState {
  const ShopHardwareLoading();
}

final class ShopHardwareReady extends ShopHardwareState {
  const ShopHardwareReady(this.hardware);

  final List<ShopHardware> hardware;

  @override
  List<Object?> get props => [hardware];
}

final class ShopHardwareFailure extends ShopHardwareState {
  const ShopHardwareFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

// ── Bloc ────────────────────────────────────────────────
/// P07 店舖硬件列表。
class ShopHardwareBloc extends Bloc<ShopHardwareEvent, ShopHardwareState> {
  ShopHardwareBloc({
    required ShopRepository shopRepository,
    required String clientCode,
    AppLogger? logger,
  }) : _repo = shopRepository,
       _clientCode = clientCode,
       _logger = logger ?? const DevAppLogger(),
       super(const ShopHardwareLoading()) {
    on<ShopHardwareStarted>(_onStarted);
  }

  final ShopRepository _repo;
  final String _clientCode;
  final AppLogger _logger;

  Future<void> _onStarted(
    ShopHardwareStarted event,
    Emitter<ShopHardwareState> emit,
  ) async {
    emit(const ShopHardwareLoading());
    try {
      final list = await _repo.fetchShopHardware(_clientCode);
      emit(ShopHardwareReady(list));
    } catch (e, st) {
      _logger.error(
        'shop.hardware_load_failed',
        {'clientCode': _clientCode},
        e,
        st,
      );
      emit(const ShopHardwareFailure(Failure(FailureCode.network)));
    }
  }
}
