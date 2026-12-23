import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import 'api_config.dart';

/// 服务端推送事件（CloudEvents 1.0，app-api-guide-new.md §9）。
/// 只带结构化字段，不含文案；文案由 UI 按 [type] 用 ARB 组装。
class JobEvent {
  const JobEvent({
    required this.type,
    required this.jobId,
    required this.jobNo,
    this.assigneeId,
    this.fromAssigneeId,
    this.toAssigneeId,
    this.id,
    this.time,
  });

  final String type;
  final String jobId;
  final String jobNo;

  /// 事件时点的负责人 staffId；job.reassigned 里恒等于 [toAssigneeId]。
  final String? assigneeId;

  /// job.reassigned：原负责人 staffId（= 我 → 单从我列表消失）。
  final String? fromAssigneeId;

  /// job.reassigned：新负责人 staffId（= 我 → 单转到我名下，需重拉）。
  final String? toAssigneeId;

  /// CloudEvents `id`：事件唯一 ID，用于去重（重连重放同一事件只提示一次）。
  final String? id;

  /// CloudEvents `time`：事件发生时间；无 id 时作去重兜底键的一部分。
  final String? time;
}

/// 服务端推送的互踢事件（session.revoked）：本设备被同工号新登录顶掉。
/// data.reason 当前只有 `signed_in_elsewhere`。
class SessionRevokedEvent {
  const SessionRevokedEvent({required this.staffId, required this.reason});

  /// 被顶号的工号（CloudEvents subject / data.staffId）。
  final String staffId;
  final String reason;
}

/// 实时事件源抽象，便于测试替换。
abstract interface class JobEventSource {
  Stream<JobEvent> get events;

  /// 连接状态：true=已连上，false=断开（用于重连后补拉）
  Stream<bool> get connection;

  /// 互踢推送（app-api-guide §9）：仅投递给被顶号工号的连接；
  /// WS 断开时的兜底是下一次 HTTP 请求收到 401101。
  Stream<SessionRevokedEvent> get sessionRevoked;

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
  JobEventGateway({
    String? url,
    Future<String?> Function()? tokenProvider,
    // 测试注入点：替换 socket 构造以离线验证连接/断开/重连语义
    io.Socket Function(String url, Map<String, dynamic> options)?
        socketFactory,
  }) : _url = url ?? ApiConfig.wsUrl,
       _tokenProvider = tokenProvider,
       _socketFactory = socketFactory ?? io.io;

  static const _types = [
    // guide §5.3 实际事件：created/updated/reassigned/deleted
    'job.created',
    'job.updated',
    'job.reassigned',
    'job.deleted',
    // 预留事件：服务端当前不会发出，先监听不碍事
    'job.cancelled',
    'job.completed',
    'job.reopened',
  ];

  final String _url;
  final Future<String?> Function()? _tokenProvider;
  final io.Socket Function(String url, Map<String, dynamic> options)
      _socketFactory;
  final _events = StreamController<JobEvent>.broadcast();
  final _connection = StreamController<bool>.broadcast();
  final _sessionRevoked = StreamController<SessionRevokedEvent>.broadcast();
  io.Socket? _socket;
  bool _wantConnect = false;
  bool _opening = false;

  @override
  Stream<JobEvent> get events => _events.stream;

  @override
  Stream<bool> get connection => _connection.stream;

  @override
  Stream<SessionRevokedEvent> get sessionRevoked => _sessionRevoked.stream;

  @override
  void connect() {
    _wantConnect = true;
    if (_socket != null || _opening) return;
    _opening = true;
    _open();
  }

  /// 握手带 auth.token（app-api-guide §9）；拿不到 token 也照常连——
  /// 服务端 AUTH_ENFORCE=false 时放行，切 true 后由 connect_error 暴露。
  Future<void> _open() async {
    String? token;
    try {
      token = await _tokenProvider?.call();
    } on Object {
      token = null;
    }
    _opening = false;
    // token 拉取期间若被 disconnect()，不再建立连接
    if (!_wantConnect || _socket != null) return;

    final socket = _socketFactory(
      _url,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': ?token})
          .build(),
    );
    _socket = socket;

    socket.onConnect((_) => _connection.add(true));
    socket.onDisconnect((_) => _connection.add(false));
    for (final type in _types) {
      socket.on(type, (dynamic payload) => _onEvent(type, payload));
    }
    socket.on('session.revoked', (dynamic payload) => _onRevoked(payload));
  }

  /// session.revoked：本设备被同号新登录顶掉 → 通知上层清会话回登录页。
  void _onRevoked(dynamic payload) {
    if (payload is! Map) return;
    final data = payload['data'];
    final staffId =
        (data is Map ? data['staffId'] : null) ?? payload['subject'];
    final reason = data is Map ? data['reason'] : null;
    if (staffId is! String) return;
    _sessionRevoked.add(
      SessionRevokedEvent(
        staffId: staffId,
        reason: reason is String ? reason : '',
      ),
    );
  }

  void _onEvent(String type, dynamic payload) {
    if (payload is! Map) return;

    final data = payload['data'];
    final jobId = (data is Map ? data['jobId'] : null) ?? payload['subject'];
    if (jobId is! String) return;

    final jobNo = data is Map ? data['jobNo'] : null;
    final assigneeId = data is Map ? data['assigneeId'] : null;
    final fromAssigneeId = data is Map ? data['fromAssigneeId'] : null;
    final toAssigneeId = data is Map ? data['toAssigneeId'] : null;
    final id = payload['id'];
    final time = payload['time'];
    _events.add(
      JobEvent(
        type: type,
        jobId: jobId,
        jobNo: jobNo is String ? jobNo : '',
        assigneeId: assigneeId is String ? assigneeId : null,
        fromAssigneeId: fromAssigneeId is String ? fromAssigneeId : null,
        toAssigneeId: toAssigneeId is String ? toAssigneeId : null,
        id: id is String ? id : null,
        time: time is String ? time : null,
      ),
    );
  }

  @override
  void disconnect() {
    _wantConnect = false;
    final socket = _socket;
    if (socket == null) return;
    _socket = null;
    socket.dispose();
    _connection.add(false);
  }

  @override
  void dispose() {
    // _open() 可能正在 await tokenProvider——置位让它返回后放弃建连，
    // 否则 socket 泄漏且后续事件写已关闭的 controller 抛 StateError
    _wantConnect = false;
    _socket?.dispose();
    _socket = null;
    _events.close();
    _connection.close();
    _sessionRevoked.close();
  }
}
