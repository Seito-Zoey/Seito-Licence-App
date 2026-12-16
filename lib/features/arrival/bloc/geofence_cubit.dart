import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';

import '../../../shared/geo/geo_utils.dart';
import '../domain/entities/device_position.dart';
import '../domain/repositories/position_source.dart';
import 'geofence_state.dart';

/// GPS 流 → 距离 → 围栏判定的纯派生 Cubit（不写服务端）。
/// 到店确认（P06）与签名复核（P21）共用；两页各自持一个实例。
class GeofenceCubit extends Cubit<GeofenceState> {
  GeofenceCubit({
    required PositionSource positionSource,
    required double targetLat,
    required double targetLng,
    this.fenceRadiusM = 100,
    this.maxAccuracyM = 50,
  }) : _source = positionSource,
       _targetLat = targetLat,
       _targetLng = targetLng,
       super(const GeofenceLocating()) {
    _sub = _source.watch().listen(
      (pos) {
        if (_simulated) return;
        final distance = GeoUtils.haversineMeters(
          pos.lat,
          pos.lng,
          _targetLat,
          _targetLng,
        );
        final lowAccuracy = pos.accuracyM > maxAccuracyM;
        emit(
          GeofenceLocated(
            position: pos,
            distanceM: distance,
            withinFence: distance <= fenceRadiusM && !lowAccuracy,
            lowAccuracy: lowAccuracy,
          ),
        );
      },
      onError: (Object e) {
        if (e is PositionSourceException) {
          emit(GeofenceUnavailable(e.reason));
        } else {
          emit(const GeofenceUnavailable('unknown'));
        }
      },
    );
  }

  final PositionSource _source;
  final double _targetLat;
  final double _targetLng;

  /// 到店围栏半径（PRD 100m）。
  final double fenceRadiusM;

  /// 精度阈值：accuracy 超过此值视为「精度不足」。
  final double maxAccuracyM;

  /// 最近一次可信位置（确认到达时随提交带上）。
  GeofenceLocated? get lastLocated =>
      state is GeofenceLocated ? state as GeofenceLocated : null;

  /// DEBUG 用：模拟定位在目标点（围栏内）。触发后忽略后续真实定位流。
  /// 仅供真机/模拟器联调进店流程；release 下直接 no-op。
  void debugSimulate() {
    if (!kDebugMode) return;
    _simulated = true;
    emit(
      GeofenceLocated(
        position: DevicePosition(
          lat: _targetLat,
          lng: _targetLng,
          accuracyM: 1,
        ),
        distanceM: 0,
        withinFence: true,
        lowAccuracy: false,
      ),
    );
  }

  bool _simulated = false;

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }

  late final StreamSubscription<dynamic> _sub;
}
