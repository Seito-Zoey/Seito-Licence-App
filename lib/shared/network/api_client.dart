import 'package:dio/dio.dart';

import '../error/failure.dart';
import '../logging/app_logger.dart';
import 'api_config.dart';
import 'api_envelope.dart';
import 'api_exception.dart';

/// 取当前 accessToken 的回调，由 auth 层注入，解耦 ApiClient 与 session 存储。
typedef TokenProvider = Future<String?> Function();

/// dio 封装：统一 baseUrl、Bearer 注入、信封解析、错误收敛。
/// 401 语义（互踢/02:00）由信封 code 判定，不走 HTTP status。
class ApiClient {
  ApiClient({required TokenProvider tokenProvider, AppLogger? logger})
    : _tokenProvider = tokenProvider,
      _logger = logger ?? const DevAppLogger(),
      _dio = Dio(
        BaseOptions(
          baseUrl: ApiConfig.baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
          headers: {'Content-Type': 'application/json'},
        ),
      ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenProvider();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;
  final TokenProvider _tokenProvider;
  final AppLogger _logger;

  /// 发 GET 并剥信封，成功返回 `data`；失败抛 [ApiException]。
  Future<Object?> get(String path, {Map<String, dynamic>? query}) =>
      _request('GET', path, query: query);

  Future<Object?> post(String path, {Object? body}) =>
      _request('POST', path, body: body);

  Future<Object?> patch(String path, {Object? body}) =>
      _request('PATCH', path, body: body);

  Future<Object?> _request(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
  }) async {
    try {
      final response = await _dio.request<Object?>(
        path,
        queryParameters: query,
        data: body,
        options: Options(method: method),
      );
      final envelope = ApiEnvelope.parse(response.data);
      if (envelope.isSuccess) return envelope.data;
      _logger.warn('api.business_error', {
        'path': path,
        'code': envelope.code,
        'traceId': envelope.traceId,
      });
      throw ApiException(
        Failure(
          ApiException.failureCodeFrom(envelope.code),
          rawCode: envelope.code,
        ),
        traceId: envelope.traceId,
      );
    } on DioException catch (e) {
      _logger.warn('api.network_error', {'path': path, 'type': '${e.type}'});
      throw const ApiException(Failure(FailureCode.network));
    }
  }
}
