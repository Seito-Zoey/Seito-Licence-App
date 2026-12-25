import 'dart:async';

import 'package:amap_flutter_location/amap_flutter_location.dart';
import 'package:amap_flutter_location/amap_location_option.dart';
import 'package:geolocator/geolocator.dart' as geo;

import '../../../shared/geo/geo_utils.dart';
import '../../../shared/logging/app_logger.dart';
import '../domain/entities/device_position.dart';
import '../domain/repositories/position_source.dart';
import 'amap_privacy.dart';

/// 高德定位源（基站/WiFi 融合定位）：iMin POS 等无 GMS、GNSS 零产出的
/// 国产终端上唯一可用通道；正常手机上与 Geolocator 并行竞速谁先回用谁。
///
/// 合规前置（缺一不可，SDK 拒绝工作）：
/// - `AmapPrivacy.agreed`（首次启动弹窗授权，见 app.dart）
/// - `setApiKey` 后 `updatePrivacyShow/updatePrivacyAgree(true)`
///
/// 坐标系说明：高德返回 GCJ-02；本类已转回 WGS-84，
/// 上层（围栏/距离/PATCH 上送）无需关心坐标系。
///
/// 并发模型：插件按 `pluginKey` 区分 native client，每个消费方
/// （current/watch）各持一个 `AMapFlutterLocation` 实例、互不干扰。
/// watch 不用 native 连续模式——iMin 上其基站监听子系统被缺权
/// SecurityException 掐死产不出数据（onceLocation 走另一条路径且
/// 已验证稳定），改为「onceLocation + 定时 startLocation」轮询模拟。
class AmapPositionSource implements PositionSource {
  AmapPositionSource({required String apiKey, AppLogger? logger})
    : _apiKey = apiKey,
      _logger = logger ?? const DevAppLogger();

  final String _apiKey;
  final AppLogger _logger;

  // 各实例事件统一扇出到消费方 handler（once/current 的 fix 也顺带喂给
  // 所有 watch 消费方——位置就是位置，来者不拒）。
  final _handlers = <int, void Function(Map<String, Object>)>{};
  int _seq = 0;
  DevicePosition? _last;
  bool _initialized = false;
  bool _loggedNoConsent = false;

  /// 隐私授权未给时快速失败，让竞速的另一条通道接管，
  /// 不把 31s 三路超时烧在注定失败的源头上。
  bool get _usable => AmapPrivacy.agreed;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    if (!_usable) {
      if (!_loggedNoConsent) {
        _loggedNoConsent = true;
        _logger.warn('amap.skip', {'reason': 'privacyNotAgreed'});
      }
      throw const PositionSourceException('privacyNotAgreed');
    }
    await _ensurePermission();
    // setApiKey 后立刻下发两条合规声明（顺序不能反）
    AMapFlutterLocation.setApiKey(_apiKey, '');
    AMapFlutterLocation.updatePrivacyShow(true, true);
    AMapFlutterLocation.updatePrivacyAgree(true);
    _initialized = true;
    _logger.info('amap.init', {});
  }

  /// 高德插件不代管系统权限（errorCode=12 缺权），复用 geolocator
  /// 的权限流（两通道共享 Android 定位权限，不重复弹框）。
  Future<void> _ensurePermission() async {
    var permission = await geo.Geolocator.checkPermission();
    if (permission == geo.LocationPermission.denied) {
      permission = await geo.Geolocator.requestPermission();
    }
    if (permission == geo.LocationPermission.denied) {
      throw const PositionSourceException('denied');
    }
    if (permission == geo.LocationPermission.deniedForever) {
      throw const PositionSourceException('deniedForever');
    }
  }

  /// 高德回调原始值是 GCJ-02，这里转回 WGS-84 再上抛
  /// （围栏/距离/PATCH 上送统一 WGS-84 域）。
  static DevicePosition? _parse(Map<String, Object> m) {
    final code = m['errorCode'];
    if (code != 0 && code != null) return null;
    final gLat = (m['latitude'] as num?)?.toDouble();
    final gLng = (m['longitude'] as num?)?.toDouble();
    if (gLat == null || gLng == null || gLat == 0 && gLng == 0) return null;
    final (lat, lng) = GeoUtils.gcj02ToWgs84(gLat, gLng);
    return DevicePosition(
      lat: lat,
      lng: lng,
      accuracyM: (m['accuracy'] as num?)?.toDouble() ?? 0,
    );
  }

  void _dispatch(Map<String, Object> m) {
    for (final h in List.of(_handlers.values)) {
      h(m);
    }
  }

  /// 新建一次定位（onceLocation）实例并启动。返回 (plugin, sub)；
  /// 调用方用完负责 stopLocation+destroy+cancel。
  /// 顺序铁律：先 listen 触发 native onListen（mEventSink 赋值），再
  /// setLocationOption/startLocation——AMapLocationClientImpl 在创建时
  /// 固化 sink，先调方法会让 impl 带着 null sink 出生，结果全被丢弃。
  (AMapFlutterLocation, StreamSubscription<Map<String, Object>>) _spawnOnce() {
    final plugin = AMapFlutterLocation();
    final sub = plugin.onLocationChanged().listen(_dispatch);
    plugin
      ..setLocationOption(
        AMapLocationOption(
          onceLocation: true,
          locationMode: AMapLocationMode.Hight_Accuracy,
          needAddress: false,
        ),
      )
      ..startLocation();
    return (plugin, sub);
  }

  int _registerHandler(void Function(Map<String, Object>) handler) {
    final id = ++_seq;
    _handlers[id] = handler;
    return id;
  }

  @override
  Future<DevicePosition> current() async {
    await _ensureInit();
    // 独立一次性实例：onceLocation 的自动 stop 不打扰任何 watch 实例。
    final first = Completer<DevicePosition>();
    void onEvent(Map<String, Object> m) {
      final err = m['errorCode'];
      if (err != null && err != 0) {
        _logger.warn('amap.current_fail', {
          'errorCode': err,
          'errorInfo': m['errorInfo'],
        });
        if (!first.isCompleted) {
          first.completeError(
            PositionSourceException('errorCode:$err ${m['errorInfo']}'),
          );
        }
        return;
      }
      final p = _parse(m);
      if (p != null && !first.isCompleted) {
        _last = p;
        first.complete(p);
      }
    }

    final id = _registerHandler(onEvent);
    final (plugin, sub) = _spawnOnce();
    final timeout = Timer(const Duration(seconds: 10), () {
      if (!first.isCompleted) {
        _logger.warn('amap.current_timeout', {'afterMs': 10000});
        first.completeError(const PositionSourceException('timeout:amap_10s'));
      }
    });
    try {
      final p = await first.future;
      _logger.info('amap.current_ok', {
        // 坐标截 3 位小数（~110m）：AppLogger 禁落坐标原文；
        // 粒度仍够分辨 GCJ-02/WGS-84 的 ~600m 偏移
        'lat': double.parse(p.lat.toStringAsFixed(3)),
        'lng': double.parse(p.lng.toStringAsFixed(3)),
        'accuracyM': p.accuracyM,
      });
      return p;
    } finally {
      timeout.cancel();
      _handlers.remove(id);
      plugin
        ..stopLocation()
        ..destroy();
      unawaited(sub.cancel());
    }
  }

  @override
  Future<DevicePosition?> lastKnown() async => _last;

  /// onceLocation 轮询模拟持续流：每次 startLocation 出一发 fix 自动停，
  /// 到点再 start。coarse（列表距离）10s、围栏等实时消费方 3s——
  /// 实际出值节奏 = interval + 单次定位耗时（iMin 约 1~2s）。
  @override
  Stream<DevicePosition> watch({bool coarse = false}) async* {
    await _ensureInit();
    final controller = StreamController<DevicePosition>();
    void onEvent(Map<String, Object> m) {
      final p = _parse(m);
      if (p != null) {
        _last = p;
        controller.add(p);
      } else if ((m['errorCode'] as num?)?.toInt() case final code?
          when code != 0) {
        _logger.warn('amap.watch_error', {
          'errorCode': code,
          'errorInfo': m['errorInfo'],
        });
      }
    }

    final id = _registerHandler(onEvent);
    final (plugin, sub) = _spawnOnce();
    final interval = coarse
        ? const Duration(seconds: 10)
        : const Duration(seconds: 3);
    final timer = Timer.periodic(interval, (_) => plugin.startLocation());
    controller.onCancel = () {
      timer.cancel();
      _handlers.remove(id);
      plugin
        ..stopLocation()
        ..destroy();
      unawaited(sub.cancel());
    };
    yield* controller.stream;
  }

  @override
  Future<void> openAppSettings() => geo.Geolocator.openAppSettings();

  @override
  Future<void> openLocationSettings() => geo.Geolocator.openLocationSettings();
}
