import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../domain/entities/delivery_info.dart';
import '../domain/repositories/delivery_repository.dart';

sealed class DeliveryEvent extends Equatable {
  const DeliveryEvent();
  @override
  List<Object?> get props => const [];
}

final class DeliveryStarted extends DeliveryEvent {
  const DeliveryStarted();
}

/// QR 倒计时到期 / 手动刷新后重新签发。
final class DeliveryQrRegenerateRequested extends DeliveryEvent {
  const DeliveryQrRegenerateRequested();
}

sealed class DeliveryState extends Equatable {
  const DeliveryState();
  @override
  List<Object?> get props => const [];
}

final class DeliveryLoading extends DeliveryState {
  const DeliveryLoading();
}

final class DeliveryReady extends DeliveryState {
  const DeliveryReady(this.info, {this.regenerating = false});

  final DeliveryInfo info;
  final bool regenerating;

  @override
  List<Object?> get props => [info, regenerating];
}

final class DeliveryFailure extends DeliveryState {
  const DeliveryFailure(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure];
}

/// P22-24：取维修单交付信息 + QR 时效重签。
/// 倒计时 UI 由 view 侧 Ticker 驱动；过期时 view 派发
/// `DeliveryQrRegenerateRequested`（droppable 防连点）。
class DeliveryBloc extends Bloc<DeliveryEvent, DeliveryState> {
  DeliveryBloc({required String jobId, required DeliveryRepository repository})
    : _jobId = jobId,
      _repo = repository,
      super(const DeliveryLoading()) {
    on<DeliveryStarted>(_onStarted);
    on<DeliveryQrRegenerateRequested>(_onRegen, transformer: droppable());
  }

  final String _jobId;
  final DeliveryRepository _repo;

  Future<void> _onStarted(
    DeliveryStarted event,
    Emitter<DeliveryState> emit,
  ) async {
    emit(const DeliveryLoading());
    try {
      emit(DeliveryReady(await _repo.fetchDelivery(_jobId)));
    } catch (_) {
      emit(const DeliveryFailure(Failure(FailureCode.network)));
    }
  }

  Future<void> _onRegen(
    DeliveryQrRegenerateRequested event,
    Emitter<DeliveryState> emit,
  ) async {
    final current = state;
    if (current is! DeliveryReady) return;
    emit(DeliveryReady(current.info, regenerating: true));
    try {
      emit(DeliveryReady(await _repo.regenerateQr(_jobId)));
    } catch (_) {
      emit(DeliveryReady(current.info));
    }
  }
}
