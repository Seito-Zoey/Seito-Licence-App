import 'dart:async';

import '../domain/entities/device_position.dart';
import '../domain/repositories/position_source.dart';

/// 多定位源并行竞速：`current()` 谁先成功用谁；全失败回最后一个错误。
/// iMin POS 上 Geolocator 三路超时（~31s）与高德秒回并行跑，
/// 拿到高德结果即返回，不等慢通道烧完。
class RacingPositionSource implements PositionSource {
  RacingPositionSource(this._sources);

  final List<PositionSource> _sources;

  @override
  Future<DevicePosition> current() async {
    Object? lastError;
    var pending = _sources.length;
    final done = Completer<DevicePosition>();
    for (final source in _sources) {
      source.current().then(
        (p) {
          if (!done.isCompleted) done.complete(p);
        },
        onError: (Object e) {
          lastError = e;
          if (--pending == 0 && !done.isCompleted) {
            done.completeError(
              lastError ?? const PositionSourceException('all_failed'),
            );
          }
        },
      );
    }
    return done.future;
  }

  @override
  Future<DevicePosition?> lastKnown() async {
    for (final source in _sources) {
      try {
        final p = await source.lastKnown();
        if (p != null) return p;
      } on Object {
        continue;
      }
    }
    return null;
  }

  @override
  Stream<DevicePosition> watch({bool coarse = false}) {
    // 合并多源流：活通道喂流，单腿失败不掐流；所有腿都失败才把错误
    // 透给下游——否则权限被拒等全灭场景永远静默（GeofenceCubit 收不到
    // GeofenceUnavailable，页面停在「定位中」且没有去设置入口）
    late final StreamController<DevicePosition> controller;
    final subs = <StreamSubscription<DevicePosition>>[];
    final failed = <int>{};
    controller = StreamController<DevicePosition>(
      onListen: () {
        for (var i = 0; i < _sources.length; i++) {
          subs.add(
            _sources[i]
                .watch(coarse: coarse)
                .listen(
                  controller.add,
                  onError: (Object e) {
                    failed.add(i);
                    if (failed.length == _sources.length &&
                        !controller.isClosed) {
                      controller.addError(e);
                    }
                  },
                ),
          );
        }
      },
      onCancel: () async {
        for (final sub in subs) {
          await sub.cancel();
        }
      },
    );
    return controller.stream;
  }

  @override
  Future<void> openAppSettings() => _sources.first.openAppSettings();

  @override
  Future<void> openLocationSettings() =>
      _sources.first.openLocationSettings();
}
