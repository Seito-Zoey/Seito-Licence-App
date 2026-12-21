import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seito_licence_app/shared/error/failure.dart';
import 'package:seito_licence_app/shared/network/api_client.dart';
import 'package:seito_licence_app/shared/network/api_exception.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => respond(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

Map<String, Object?> _envelope(int code, {Object? data}) => {
  'code': code,
  'message': 'msg',
  'data': data,
  'traceId': 'trace-1',
  'timestamp': '2026-12-15T00:00:00.000Z',
};

ApiClient _client(
  ResponseBody Function(RequestOptions) respond, {
  Future<bool> Function()? isOnline,
}) {
  final dio = Dio()..httpClientAdapter = _FakeAdapter(respond);
  return ApiClient(
    tokenProvider: () async => null,
    dio: dio,
    isOnline: isOnline,
  );
}

Future<ApiException> _captureError(ApiClient client) async {
  try {
    await client.get('/jobs/J1');
  } on ApiException catch (e) {
    return e;
  }
  fail('expected ApiException');
}

void main() {
  test('200 + 成功信封：返回 data', () async {
    final client = _client((_) => _json(200, _envelope(200000, data: {'ok': 1})));

    expect(await client.get('/jobs/J1'), {'ok': 1});
  });

  test('404 + 404100（非 2xx）：映射为 jobNotFound，而不是 network', () async {
    final client = _client((_) => _json(404, _envelope(404100)));

    final error = await _captureError(client);

    expect(error.failure.code, FailureCode.jobNotFound);
    expect(error.failure.rawCode, 404100);
    expect(error.traceId, 'trace-1');
  });

  test('409 + 409101：映射为 idempotentConflict', () async {
    final client = _client((_) => _json(409, _envelope(409101)));

    expect((await _captureError(client)).failure.code, FailureCode.idempotentConflict);
  });

  test('429 + 429100：映射为 rateLimited', () async {
    final client = _client((_) => _json(429, _envelope(429100)));

    expect((await _captureError(client)).failure.code, FailureCode.rateLimited);
  });

  test('429 + 429200（OTP 重发冷却）：rateLimited + retryAfterSec 透传', () async {
    final client = _client(
      (_) => _json(
        429,
        _envelope(429200, data: {
          'retryAfterSec': 37,
          'cooldownEndsAt': '2026-12-18T02:50:00.000Z',
        }),
      ),
    );

    final error = await _captureError(client);

    expect(error.failure.code, FailureCode.rateLimited);
    expect(error.failure.rawCode, 429200);
    expect(error.failure.retryAfterSec, 37);
  });

  test('非信封响应（502 HTML）：按 HTTP 状态兜底为 server', () async {
    final client = _client(
      (_) => ResponseBody.fromString('<html>bad gateway</html>', 502, headers: {
        Headers.contentTypeHeader: ['text/html'],
      }),
    );

    expect((await _captureError(client)).failure.code, FailureCode.server);
  });

  test('连接错误 + 设备离线：映射为 offline', () async {
    final client = _client(
      (options) => throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      ),
      isOnline: () async => false,
    );

    expect((await _captureError(client)).failure.code, FailureCode.offline);
  });

  test('连接错误 + 已联网：映射为 network', () async {
    final client = _client(
      (options) => throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      ),
      isOnline: () async => true,
    );

    expect((await _captureError(client)).failure.code, FailureCode.network);
  });
}
