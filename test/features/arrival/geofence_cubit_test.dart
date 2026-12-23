import 'package:bloc_test/bloc_test.dart';
import 'package:seito_licence_app/features/arrival/bloc/geofence_cubit.dart';
import 'package:seito_licence_app/features/arrival/bloc/geofence_state.dart';
import 'package:seito_licence_app/features/arrival/domain/entities/device_position.dart';
import 'package:seito_licence_app/features/arrival/domain/repositories/position_source.dart';
import 'package:seito_licence_app/shared/geo/geo_utils.dart';
import 'package:test/test.dart';

class _FakePositionSource implements PositionSource {
  @override
  Future<DevicePosition?> lastKnown() async => null;

  @override
  Future<DevicePosition> current() =>
      throw UnimplementedError('not used in geofence tests');

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}

  _FakePositionSource(this.stream);
  final Stream<DevicePosition> stream;
  @override
  Stream<DevicePosition> watch({bool coarse = false}) => stream;
}

const _shopLat = 22.2988;
const _shopLng = 114.1722;

DevicePosition _at(double lat, double lng, {double accuracy = 10}) =>
    DevicePosition(lat: lat, lng: lng, accuracyM: accuracy);

void main() {
  blocTest<GeofenceCubit, GeofenceState>(
    'emits located states from position stream',
    build: () => GeofenceCubit(
      positionSource: _FakePositionSource(Stream.fromIterable([
        _at(_shopLat, _shopLng), // 距离 0
        _at(22.30, 114.18), // 远处
      ])),
      targetLat: _shopLat,
      targetLng: _shopLng,
    ),
    expect: () => [
      isA<GeofenceLocated>()
          .having((s) => s.distanceM, 'distance', 0.0)
          .having((s) => s.withinFence, 'within', true),
      isA<GeofenceLocated>()
          .having((s) => s.withinFence, 'within', false),
    ],
  );

  blocTest<GeofenceCubit, GeofenceState>(
    'marks withinFence=false when accuracy is poor even if close',
    build: () => GeofenceCubit(
      positionSource:
          _FakePositionSource(Stream.value(_at(_shopLat, _shopLng, accuracy: 80))),
      targetLat: _shopLat,
      targetLng: _shopLng,
    ),
    expect: () => [
      isA<GeofenceLocated>()
          .having((s) => s.lowAccuracy, 'lowAccuracy', true)
          .having((s) => s.withinFence, 'within', false),
    ],
  );

  blocTest<GeofenceCubit, GeofenceState>(
    'maps PositionSourceException to unavailable with reason',
    build: () => GeofenceCubit(
      positionSource: _FakePositionSource(
          Stream.error(const PositionSourceException('denied'))),
      targetLat: _shopLat,
      targetLng: _shopLng,
    ),
    expect: () => [
      isA<GeofenceUnavailable>().having((s) => s.reason, 'reason', 'denied'),
    ],
  );

  test('distance uses WGS-84 haversine (fence is 100m)', () {
    final d = GeoUtils.haversineMeters(_shopLat, _shopLng, 22.2997, 114.1722);
    expect(d, greaterThan(80));
    expect(d, lessThan(120));
  });
}
