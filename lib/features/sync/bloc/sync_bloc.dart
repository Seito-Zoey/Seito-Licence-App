import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/logging/app_logger.dart';
import '../../../shared/network/api_client.dart';
import '../../../shared/network/api_exception.dart';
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

/// 同步编排：enqueue → 回网 flush → 逐条打到对应端点。
/// `/sync/batch` 已停用（501）：job.* 走 PATCH staff-status（submit 暂无可写端点），
/// 单条失败只标该条 failed，其余继续（失败可重传）。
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
    // /sync/batch 已停用（501）：逐条打到对应端点，单条失败不影响其余。
    var failures = 0;
    Object? lastError;
    for (final op in batch) {
      try {
        await _sendOp(op);
        await _outbox.markSynced([op.opId]);
      } catch (e) {
        failures++;
        lastError = e;
        await _outbox.markFailed([op.opId]);
        _logger.warn('sync.op_failed', {'opId': op.opId, 'error': '$e'});
      }
    }
    _logger.info('sync.flushed', {
      'count': batch.length,
      'failed': failures,
    });
    if (failures == 0) {
      emit(SyncIdle(pendingCount: await _outbox.pendingCount()));
    } else {
      emit(
        SyncFailed(
          _failureOf(lastError),
          pendingCount: await _outbox.pendingCount(),
        ),
      );
      _logger.error('sync.flush_partial_failed', {
        'failed': failures,
      }, lastError, null);
    }
  }

  /// outbox op → 当前契约的端点（app-api-guide §4/§5）。
  /// photo.upload 维修单模块未实现，抛 UnsupportedError 标 failed。
  Future<void> _sendOp(SyncOperation op) {
    switch (op.type) {
      case SyncOpType.jobDepart:
        return _staffStatus(op.jobId, 'EN_ROUTE', extra: {
          if (op.payload['lat'] != null) 'lat': op.payload['lat'],
          if (op.payload['lng'] != null) 'lng': op.payload['lng'],
          'coordSystem': 'WGS84',
        });
      case SyncOpType.jobCancelDepart:
        return _staffStatus(op.jobId, 'PENDING');
      case SyncOpType.jobArrive:
        return _staffStatus(op.jobId, 'ON_SITE', extra: {
          'lat': op.payload['lat'],
          'lng': op.payload['lng'],
          'coordSystem': 'WGS84',
        });
      case SyncOpType.jobCancelArrive:
        return _staffStatus(op.jobId, 'EN_ROUTE');
      case SyncOpType.jobSubmit:
        // 完工走 staff-status COMPLETED，后端判断是否放行（record.submit
        // 仍未实现，提交的是完工信号而非维修单数据）
        return _staffStatus(op.jobId, 'COMPLETED');
      case SyncOpType.photoUpload:
        throw UnsupportedError('photo.upload：维修单模块未实现');
    }
  }

  Future<void> _staffStatus(
    String jobId,
    String status, {
    Map<String, Object?> extra = const {},
  }) => _api.patch(
    '/jobs/$jobId/staff-status',
    body: {'status': status, ...extra},
  );

  /// ApiException 透传业务码（illegalTransition/geofenceReject 等），其余兜底 unknown。
  Failure _failureOf(Object? error) =>
      error is ApiException ? error.failure : const Failure(FailureCode.unknown);

  @override
  Future<void> close() {
    _connSub?.cancel();
    _retryTimer?.cancel();
    return super.close();
  }
}
