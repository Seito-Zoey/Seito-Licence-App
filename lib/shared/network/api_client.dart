import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';

import '../error/failure.dart';
import '../logging/app_logger.dart';
import 'api_config.dart';
import 'api_envelope.dart';
import 'api_exception.dart';

/// 取当前 accessToken 的回调，由 auth 层注入，解耦 ApiClient 与 session 存储。
typedef TokenProvider = Future<String?> Function();

/// 信封码触发会话清理的回调（app-api-guide §1.3）：
/// 401100 → 清本地 token 回登录页；401101/401102（预留）→ 会话失效页。
/// 由 app 装配层在 AuthBloc 创建后注入。
typedef UnauthorizedHandler = void Function(int envelopeCode);

/// dio 封装：统一 baseUrl、Bearer 注入、信封解析、错误收敛。
///
/// 后端所有业务错误都是「非 2xx + 信封」，因此这里放行所有状态码
/// （`validateStatus: (_) => true`），再由信封 `code` 判定成败；
/// 只有拿不到信封时才按 HTTP 状态码兜底。
class ApiClient {
  ApiClient({
    required TokenProvider tokenProvider,
    AppLogger? logger,
    Future<bool> Function()? isOnline,
    Dio? dio,
  }) : _tokenProvider = tokenProvider,
       _logger = logger ?? const DevAppLogger(),
       _isOnline = isOnline,
       _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = ApiConfig.baseUrl
      ..connectTimeout = const Duration(seconds: 10)
      ..receiveTimeout = const Duration(seconds: 20)
      ..headers['Content-Type'] = 'application/json'
      ..validateStatus = (_) => true;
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
  final Future<bool> Function()? _isOnline;

  /// 收到 401100/401101/401102 时回调（装配层注入，转 AuthBloc 事件）。
  UnauthorizedHandler? onUnauthorized;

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
      return _unwrap(path, response);
    } on DioException catch (e) {
      throw await _mapDioException(e, path);
    }
  }

  /// 剥信封：成功返回 data；失败抛带业务码的 [ApiException]。
  Object? _unwrap(String path, Response<Object?> response) {
    final envelope = ApiEnvelope.parse(response.data);

    if (envelope.code == -1) {
      // 不是信封（网关 HTML、空响应等），按 HTTP 状态兜底
      final status = response.statusCode ?? 0;
      _logger.warn('api.non_envelope_response', {
        'path': path,
        'status': status,
      });
      throw ApiException(
        Failure(
          status >= 500 ? FailureCode.server : FailureCode.badRequest,
        ),
      );
    }

    if (envelope.isSuccess) return envelope.data;

    _logger.warn('api.business_error', {
      'path': path,
      'code': envelope.code,
      'traceId': envelope.traceId,
    });
    _notifyUnauthorized(envelope.code);
    throw ApiException(
      Failure(
        ApiException.failureCodeFrom(envelope.code),
        rawCode: envelope.code,
        retryAfterSec: _retryAfterSec(envelope.data),
        remainingAttempts: _remainingAttempts(envelope.data),
      ),
      traceId: envelope.traceId,
    );
  }

  /// 错误 data 里的重试提示（429200: `{retryAfterSec, cooldownEndsAt}`）。
  static int? _retryAfterSec(Object? data) => data is Map<String, dynamic>
      ? (data['retryAfterSec'] as num?)?.toInt()
      : null;

  /// 错误 data 里的剩余次数（401103 验证码错误: `{remainingAttempts}`）。
  static int? _remainingAttempts(Object? data) => data is Map<String, dynamic>
      ? (data['remainingAttempts'] as num?)?.toInt()
      : null;

  /// 仅「真掉线」码（401100-401102）触发；OTP 的 401103-105 是表单错误不触发。
  void _notifyUnauthorized(int envelopeCode) {
    if (envelopeCode >= 401100 && envelopeCode <= 401102) {
      onUnauthorized?.call(envelopeCode);
    }
  }

  /// dio 层异常分类：断网 / 超时 / 服务器不可用，不再一律当作 network。
  Future<ApiException> _mapDioException(DioException e, String path) async {
    final body = e.response?.data;
    if (body is Map<String, dynamic> && body.containsKey('code')) {
      final envelope = ApiEnvelope.parse(body);
      _logger.warn('api.business_error', {
        'path': path,
        'code': envelope.code,
        'traceId': envelope.traceId,
      });
      _notifyUnauthorized(envelope.code);
      return ApiException(
        Failure(
          ApiException.failureCodeFrom(envelope.code),
          rawCode: envelope.code,
          retryAfterSec: _retryAfterSec(envelope.data),
          remainingAttempts: _remainingAttempts(envelope.data),
        ),
        traceId: envelope.traceId,
      );
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        _logger.warn('api.timeout', {'path': path, 'type': '${e.type}'});
        return const ApiException(Failure(FailureCode.timeout));
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode ?? 0;
        _logger.warn('api.bad_response', {'path': path, 'status': status});
        return ApiException(
          Failure(
            status >= 500 ? FailureCode.server : FailureCode.badRequest,
          ),
        );
      case DioExceptionType.connectionError:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
      case DioExceptionType.cancel:
        final online = await _checkOnline();
        _logger.warn('api.network_error', {
          'path': path,
          'type': '${e.type}',
          'online': online,
        });
        return ApiException(
          Failure(online ? FailureCode.network : FailureCode.offline),
        );
    }
  }

  /// 是否在线：可注入（测试），默认用 connectivity_plus 判定。
  Future<bool> _checkOnline() async {
    final injected = _isOnline;
    if (injected != null) return injected();

    try {
      final results = await Connectivity().checkConnectivity();
      return results.any((result) => result != ConnectivityResult.none);
    } on Object {
      // 拿不到连通性时按「有网但请求失败」处理，避免误报断网
      return true;
    }
  }
}
