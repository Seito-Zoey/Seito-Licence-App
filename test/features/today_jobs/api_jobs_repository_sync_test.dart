import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/features/today_jobs/data/repositories/api_jobs_repository.dart';
import 'package:seito_licence_app/shared/error/failure.dart';
import 'package:seito_licence_app/shared/network/api_client.dart';
import 'package:seito_licence_app/shared/network/api_exception.dart';

class _FakeApi extends ApiClient {
  _FakeApi({this.resultCode = 200000}) : super(tokenProvider: () async => null);

  final int resultCode;
  final posts = <Map<String, Object?>>[];
  int getCalls = 0;

  @override
  Future<Object?> post(String path, {Object? body}) async {
    posts.add({'path': path, 'body': body});
    return {
      'results': [
        {'opId': 'op-1', 'code': resultCode},
      ],
    };
  }

  @override
  Future<Object?> get(String path, {Map<String, dynamic>? query}) async {
    getCalls++;
    return {'jobs': <Object?>[]};
  }
}

Map<String, Object?> _firstOperation(_FakeApi api) {
  final body = api.posts.single['body']! as Map<String, Object?>;
  final ops = body['operations']! as List<Object?>;
  return ops.single! as Map<String, Object?>;
}

void main() {
  test('depart：POST /sync/batch 携带 job.depart，成功后刷新列表', () async {
    final api = _FakeApi();
    final repo = ApiJobsRepository(api);

    await repo.depart('J2026-1001');
    await Future<void>.delayed(const Duration(milliseconds: 400));

    expect(api.posts.single['path'], '/sync/batch');
    final op = _firstOperation(api);
    expect(op['type'], 'job.depart');
    expect(op['opId'], isA<String>());
    expect(op['payload'], {'jobId': 'J2026-1001'});
    expect(api.getCalls, 1, reason: '成功后应触发一次刷新');
  });

  test('arrive：payload 带经纬度', () async {
    final api = _FakeApi();
    final repo = ApiJobsRepository(api);

    await repo.arrive('J2026-1001', lat: 22.2989, lng: 114.1723);

    expect(_firstOperation(api)['payload'], {
      'jobId': 'J2026-1001',
      'lat': 22.2989,
      'lng': 114.1723,
    });
  });

  test('围栏拒绝：results[0].code=403101 抛 ApiException(geofenceReject)', () async {
    final api = _FakeApi(resultCode: 403101);
    final repo = ApiJobsRepository(api);

    await expectLater(
      repo.arrive('J2026-1001', lat: 22.4, lng: 114.3),
      throwsA(
        isA<ApiException>()
            .having((e) => e.failure.code, 'code', FailureCode.geofenceReject)
            .having((e) => e.failure.rawCode, 'rawCode', 403101),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(api.getCalls, 0, reason: '失败不应触发刷新');
  });
}
