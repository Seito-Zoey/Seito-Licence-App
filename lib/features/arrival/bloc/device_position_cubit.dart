import 'dart:async';

import 'package:bloc/bloc.dart';

import '../../../shared/geo/geo_utils.dart';
import '../../../shared/logging/app_logger.dart';
import '../domain/entities/device_position.dart';
import '../domain/repositories/position_source.dart';

/// App 级常驻定位状态：lastKnown 秒出值 + `watch(coarse: true)` 粗粒度流。
/// 供给首页「距離」等低频展示；P06 围栏页仍走自己的高精度 `watch()`——
/// 两条订阅在 `AmapPositionSource` 内以请求栈共存，互不掐断。
///
/// emit 噪声门（控制列表重建/距离抖动）：位移 <50m 或在 fix 自身误差
/// 半径内的事件丢弃——原地不动时距离数字保持稳定。
class DevicePositionCubit extends Cubit<DevicePosition?> {
  DevicePositionCubit({required PositionSource source, AppLogger? logger})
    : _source = source,
      _logger = logger ?? const DevAppLogger(),
      super(null);

  static const _minMoveM = 50.0;
  static const _retryDelay = Duration(seconds: 30);

  final PositionSource _source;
  final AppLogger _logger;

  StreamSubscription<DevicePosition>? _sub;
  Timer? _retryTimer;
  DevicePosition? _lastEmitted;
  bool _started = false;

  /// 启动常驻订阅（幂等）。列表页进入时调用即可。
  void ensureStarted() {
    if (_started || isClosed) return;
    _started = true;
    _seed();
  }

  /// 手动刷新（下拉刷新场景）：一次性 current()，走与流事件相同的
  /// 噪声门——位移在误差半径内不 emit，否则每次下拉都因 fix 抖动跳数字。
  Future<void> refresh() async {
    try {
      _onPosition(await _source.current());
    } on Object catch (e) {
      _logger.warn('position.refresh_fail', {'error': '$e'});
    }
  }

  Future<void> _seed() async {
    try {
      final last = await _source.lastKnown();
      if (last != null && !isClosed) {
        _lastEmitted = last;
        emit(last);
      }
    } on Object catch (e) {
      _logger.warn('position.lastKnown_fail', {'error': '$e'});
    }
    _startWatch();
  }

  void _startWatch() {
    _sub?.cancel();
    _sub = _source
        .watch(coarse: true)
        .listen(
          _onPosition,
          onError: (Object e) {
            _logger.warn('position.watch_error', {'error': '$e'});
            if (!isClosed) {
              _retryTimer?.cancel();
              _retryTimer = Timer(_retryDelay, _startWatch);
            }
          },
        );
  }

  void _onPosition(DevicePosition p) {
    final last = _lastEmitted;
    if (last != null) {
      final moved = GeoUtils.haversineMeters(
        last.lat,
        last.lng,
        p.lat,
        p.lng,
      );
      // 位移小于 fix 自身误差半径即噪声（iMin 网络定位 accuracy ~25-75m），
      // 原地不动时距离不该随每次 fix 抖动；真移动总能越过误差半径
      if (moved < _minMoveM || moved < p.accuracyM) return;
    }
    _lastEmitted = p;
    emit(p);
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    _retryTimer?.cancel();
    return super.close();
  }
}
