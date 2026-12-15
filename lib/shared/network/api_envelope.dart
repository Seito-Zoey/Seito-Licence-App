/// 统一响应信封（docs/03-api-contract.md §1.1）：
/// `{code, message, data, traceId, timestamp}`，`code` 是唯一判断依据。
class ApiEnvelope {
  const ApiEnvelope({
    required this.code,
    required this.message,
    required this.data,
    required this.traceId,
    required this.timestamp,
  });

  final int code;
  final String message;
  final Object? data;
  final String traceId;
  final String timestamp;

  /// 成功区间：[200000, 300000)。
  bool get isSuccess => code >= 200000 && code < 300000;

  static ApiEnvelope parse(Object? json) {
    if (json is! Map<String, dynamic>) {
      return const ApiEnvelope(
        code: -1,
        message: 'malformed response',
        data: null,
        traceId: '',
        timestamp: '',
      );
    }
    return ApiEnvelope(
      code: (json['code'] as num?)?.toInt() ?? -1,
      message: (json['message'] as String?) ?? '',
      data: json['data'],
      traceId: (json['traceId'] as String?) ?? '',
      timestamp: (json['timestamp'] as String?) ?? '',
    );
  }
}
