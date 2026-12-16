import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../../../shared/network/api_client.dart';
import '../domain/entities/sync_operation.dart';
import '../domain/repositories/outbox_store.dart';

sealed class SyncEvent extends Equatable {
  const SyncEvent();
  @override
  List<Object?> get props => const [];
}

/// 监听连通性 + 周期兜底。
final class SyncStarted extends SyncEvent {
  const SyncStarted();
}

/// 本地写路径入队一条 op（各 repository 调用）。
final class SyncEnqueueRequested extends SyncEvent {
  const SyncEnqueueRequested(this.op);
  final SyncOperation op;
  @override
  List<Object?> get props => [op];
}

/// 触发一次冲刷（回网/手动同步/周期）。
final class SyncFlushRequested extends SyncEvent {
  const SyncFlushRequested();
}

sealed class SyncState extends Equatable {
  const SyncState();
  @override
  List<Object?> get props => const [];
}

final class SyncIdle extends SyncState {
  const SyncIdle({this.pendingCount = 0, this.online = true});

  final int pendingCount;
  final bool online;

  @override
  List<Object?> get props => [pendingCount, online];
}

final class SyncFlushing extends SyncState {
  const SyncFlushing(this.pendingCount);
  final int pendingCount;
  @override
  List<Object?> get props => [pendingCount];
}

final class SyncFailed extends SyncState {
  const SyncFailed(this.failure, {this.pendingCount = 0});
  final Failure failure;
  final int pendingCount;
  @override
  List<Object?> get props => [failure, pendingCount];
}

/// 同步编排：enqueue → 回网 flush → POST /sync/batch（opId 幂等）。
/// 失败整批回 pending（服务端按 opId 去重，重传安全）。
class SyncBloc extends Bloc<SyncEvent, SyncState> {
  SyncBloc({
    required OutboxStore outbox,
    required ApiClient apiClient,
    Connectivity? connectivity,
    AppLogger? logger,
  }) : _outbox = outbox,
       _api = apiClient,
       _connectivity = connectivity ?? Connectivity(),
       _logger = logger ?? const DevAppLogger(),
       super(const SyncIdle()) {
    on<SyncStarted>(_onStarted);
    on<SyncEnqueueRequested>(_onEnqueue);
    on<SyncFlushRequested>(_onFlush, transformer: droppable());
  }

  final OutboxStore _outbox;
  final ApiClient _api;
  final Connectivity _connectivity;
  final AppLogger _logger;

  StreamSubscription<List<ConnectivityResult>>? _connSub;
  Timer? _retryTimer;

  Future<void> _onStarted(SyncStarted event, Emitter<SyncState> emit) async {
    _connSub ??= _connectivity.onConnectivityChanged.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online) add(const SyncFlushRequested());
    });
    // 周期兜底：每 60s 尝试一次（推送不可达时也能补传）。
    _retryTimer ??= Timer.periodic(const Duration(seconds: 60), (_) {
      add(const SyncFlushRequested());
    });
    emit(SyncIdle(pendingCount: await _outbox.pendingCount()));
  }

  Future<void> _onEnqueue(
    SyncEnqueueRequested event,
    Emitter<SyncState> emit,
  ) async {
    await _outbox.enqueue(event.op);
    final count = await _outbox.pendingCount();
    emit(SyncIdle(pendingCount: count));
    add(const SyncFlushRequested());
  }

  Future<void> _onFlush(
    SyncFlushRequested event,
    Emitter<SyncState> emit,
  ) async {
    final batch = await _outbox.pending();
    if (batch.isEmpty) return;
    final online = (await _connectivity.checkConnectivity()).any(
      (r) => r != ConnectivityResult.none,
    );
    if (!online) {
      emit(SyncIdle(pendingCount: batch.length, online: false));
      return;
    }
    emit(SyncFlushing(batch.length));
    final ids = batch.map((o) => o.opId).toList();
    await _outbox.markInFlight(ids);
    try {
      // 契约见 api-reference §6：operations/opId/type/clientTs/payload；
      // 服务端按 opId 幂等，失败可整批重传。jobId 包在 payload 里。
      await _api.post(
        '/sync/batch',
        body: {
          'operations': [
            for (final o in batch)
              {
                'opId': o.opId,
                'type': o.type.wireName,
                'clientTs': o.createdAt.toUtc().toIso8601String(),
                'payload': {'jobId': o.jobId, ...o.payload},
              },
          ],
        },
      );
      await _outbox.markSynced(ids);
      _logger.info('sync.flushed', {'count': batch.length});
      emit(SyncIdle(pendingCount: await _outbox.pendingCount()));
    } catch (e, st) {
      await _outbox.markFailed(ids);
      _logger.error('sync.flush_failed', {'count': batch.length}, e, st);
      emit(
        SyncFailed(
          const Failure(FailureCode.network),
          pendingCount: batch.length,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _connSub?.cancel();
    _retryTimer?.cancel();
    return super.close();
  }
}
