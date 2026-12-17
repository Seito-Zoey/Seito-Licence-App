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
    this.assigneeId,
    this.id,
    this.time,
  });

  final String type;
  final String jobId;
  final String jobNo;

  /// 事件时点的负责人 staffId；updated 里 != 当前登录者 = 被转派。
  final String? assigneeId;

  /// CloudEvents `id`：事件唯一 ID，用于去重（重连重放同一事件只提示一次）。
  final String? id;

  /// CloudEvents `time`：事件发生时间；无 id 时作去重兜底键的一部分。
  final String? time;
}

/// 实时事件源抽象，便于测试替换。
abstract interface class JobEventSource {
  Stream<JobEvent> get events;

  /// 连接状态：true=已连上，false=断开（用于重连后补拉）
  Stream<bool> get connection;

  void connect();

  /// 断开连接（登出/会话结束时调用）；可再次 [connect]。
  void disconnect();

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
    'job.cancelled',
    'job.completed',
    'job.reopened',
    // 预留事件：服务端当前不会发出，先监听不碍事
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
    final assigneeId = data is Map ? data['assigneeId'] : null;
    final id = payload['id'];
    final time = payload['time'];
    _events.add(
      JobEvent(
        type: type,
        jobId: jobId,
        jobNo: jobNo is String ? jobNo : '',
        assigneeId: assigneeId is String ? assigneeId : null,
        id: id is String ? id : null,
        time: time is String ? time : null,
      ),
    );
  }

  @override
  void disconnect() {
    final socket = _socket;
    if (socket == null) return;
    _socket = null;
    socket.dispose();
    _connection.add(false);
  }

  @override
  void dispose() {
    _socket?.dispose();
    _socket = null;
    _events.close();
    _connection.close();
  }
}
