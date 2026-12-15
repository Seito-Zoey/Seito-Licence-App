import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import 'api_config.dart';

/// 服务端推送事件（CloudEvents 1.0，docs/03-api-contract.md §9）。
/// 只带结构化字段，不含文案；文案由 UI 按 [type] 用 ARB 组装。
class JobEvent {
  const JobEvent({
    required this.type,
    required this.jobId,
    required this.jobNo,
  });

  final String type;
  final String jobId;
  final String jobNo;
}

/// 实时事件源抽象，便于测试替换。
abstract interface class JobEventSource {
  Stream<JobEvent> get events;

  /// 连接状态：true=已连上，false=断开（用于重连后补拉）
  Stream<bool> get connection;

  void connect();

  void dispose();
}

/// Socket.IO 客户端（命名空间 `/ws`）。
///
/// TODO(push): 服务端目前不按 assigneeId 过滤，任何人都会收到全部工单事件；
/// 接入登录后应改为按 staffId 分房间投递。
class JobEventGateway implements JobEventSource {
  JobEventGateway({String? url}) : _url = url ?? ApiConfig.wsUrl;

  static const _types = [
    'job.created',
    'job.updated',
    'job.deleted',
    'job.reassigned',
  ];

  final String _url;
  final _events = StreamController<JobEvent>.broadcast();
  final _connection = StreamController<bool>.broadcast();
  io.Socket? _socket;

  @override
  Stream<JobEvent> get events => _events.stream;

  @override
  Stream<bool> get connection => _connection.stream;

  @override
  void connect() {
    if (_socket != null) return;

    final socket = io.io(
      _url,
      io.OptionBuilder().setTransports(['websocket']).build(),
    );
    _socket = socket;

    socket.onConnect((_) => _connection.add(true));
    socket.onDisconnect((_) => _connection.add(false));
    for (final type in _types) {
      socket.on(type, (dynamic payload) => _onEvent(type, payload));
    }
  }

  void _onEvent(String type, dynamic payload) {
    if (payload is! Map) return;

    final data = payload['data'];
    final jobId = (data is Map ? data['jobId'] : null) ?? payload['subject'];
    if (jobId is! String) return;

    final jobNo = data is Map ? data['jobNo'] : null;
    _events.add(
      JobEvent(type: type, jobId: jobId, jobNo: jobNo is String ? jobNo : ''),
    );
  }

  @override
  void dispose() {
    _socket?.dispose();
    _socket = null;
    _events.close();
    _connection.close();
  }
}
