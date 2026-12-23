import 'dart:async';

import 'package:bloc/bloc.dart';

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
    DevicePosition? initialPosition,
  }) : _source = positionSource,
       _targetLat = targetLat,
       _targetLng = targetLng,
       super(const GeofenceLocating()) {
    // 首帧种子（如 DevicePositionCubit 的最新值）：进页距离与列表一致，
    // 自己的 fix 到达后按实况刷新，不会出现「人没动数字变了」。
    // 精度不达标的种子不播——只会先闪「精度不足」再被真 fix 顶掉
    if (initialPosition != null &&
        initialPosition.accuracyM <= maxAccuracyM) {
      emit(_locate(initialPosition));
    }
    _sub = _source.watch().listen(
      (pos) => emit(_locate(pos)),
      onError: (Object e) {
        if (e is PositionSourceException) {
          emit(GeofenceUnavailable(e.reason));
        } else {
          emit(const GeofenceUnavailable('unknown'));
        }
      },
    );
  }

  GeofenceLocated _locate(DevicePosition pos) {
    final distance = GeoUtils.haversineMeters(
      pos.lat,
      pos.lng,
      _targetLat,
      _targetLng,
    );
    final lowAccuracy = pos.accuracyM > maxAccuracyM;
    return GeofenceLocated(
      position: pos,
      distanceM: distance,
      withinFence: distance <= fenceRadiusM && !lowAccuracy,
      lowAccuracy: lowAccuracy,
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

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }

  late final StreamSubscription<dynamic> _sub;
}
