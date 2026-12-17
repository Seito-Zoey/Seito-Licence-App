import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/logging/app_logger.dart';
import '../../../shared/network/job_event_gateway.dart';
import '../../today_jobs/bloc/today_jobs_bloc.dart';
import '../../today_jobs/bloc/today_jobs_event.dart';
import '../../today_jobs/bloc/today_jobs_state.dart';
import '../domain/entities/push_message.dart';
import '../domain/repositories/push_gateway.dart';

/// 推送分发态：最近一条业务消息（view 消费做 SnackBar/角标）。
final class NotificationsState extends Equatable {
  const NotificationsState({
    this.lastMessage,
    this.lastSeenAt,
    this.lastJobEvent,
  });

  final PushMessage? lastMessage;
  final DateTime? lastSeenAt;

  /// 最近一次需提示用户的工单事件（type 决定文案，jobNo 填参数）
  final JobEvent? lastJobEvent;

  @override
  List<Object?> get props => [lastMessage, lastSeenAt, lastJobEvent];
}

/// 推送 → 领域事件分发（PRD 3.2）：
/// - job.created → 新工单提示；job.updated → 内容变更提示；
/// - 转派（updated.assigneeId!=我 或 job.reassigned）→ 转派提示；
/// - cancelled/completed/reopened → 对应提示；
/// - 所有 job.* 事件都触发列表重拉（repo 侧也有兜底）。
/// 服务端目前全量广播，靠 assigneeId + 列表成员关系过滤掉他人工单事件。
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({
    required PushGateway gateway,
    required TodayJobsBloc todayJobsBloc,
    JobEventSource? jobEvents,
    String? Function()? myStaffId,
    bool Function(String jobId)? isRecentLocalOp,
    AppLogger? logger,
  })  : _gateway = gateway,
        _jobs = todayJobsBloc,
        _myStaffId = myStaffId,
        _isRecentLocalOp = isRecentLocalOp,
        _logger = logger ?? const DevAppLogger(),
        super(const NotificationsState()) {
    _sub = _gateway.messages.listen(_dispatch);
    _seedJobIds(_jobs.state);
    _jobsSub = _jobs.stream.listen(_seedJobIds);
    _jobSub = jobEvents?.events.listen(_onJobEvent);
  }

  final PushGateway _gateway;
  final TodayJobsBloc _jobs;
  final String? Function()? _myStaffId;
  final bool Function(String jobId)? _isRecentLocalOp;
  final AppLogger _logger;
  late final StreamSubscription<PushMessage> _sub;
  StreamSubscription<JobEvent>? _jobSub;
  StreamSubscription<TodayJobsState>? _jobsSub;

  /// 当前登录员工名下工单的 jobId 集（转派/删除提示的成员判定依据）
  Set<String> _myJobIds = const {};

  /// 已处理事件键（CloudEvents id，或 type+jobId+time 兜底）：
  /// 重连重放同一事件不重复提示；不同编辑事件 id 不同，不会被误吞。
  final Set<String> _seenEventKeys = {};

  /// 无 id/time 的事件按 (type, jobId) 做短窗口去重：重放集中在连接抖动期，
  /// 超过窗口的视为新一次变更照常提示（避免吞掉同单的连续真实编辑）。
  final Map<String, DateTime> _seenKeyless = {};

  String? _dedupeKey(JobEvent e) {
    if (e.id != null) return e.id;
    if (e.time != null) return '${e.type}:${e.jobId}:${e.time}';
    return null;
  }

  bool _isDuplicate(JobEvent e) {
    final key = _dedupeKey(e);
    if (key != null) {
      if (_seenEventKeys.length > 500) _seenEventKeys.clear();
      return !_seenEventKeys.add(key);
    }
    final now = DateTime.now();
    final fallbackKey = '${e.type}:${e.jobId}';
    final last = _seenKeyless[fallbackKey];
    _seenKeyless[fallbackKey] = now;
    return last != null &&
        now.difference(last) < const Duration(seconds: 3);
  }

  void _seedJobIds(TodayJobsState s) {
    if (s is TodayJobsLoadSuccess) {
      _myJobIds = s.jobs.map((j) => j.jobId).toSet();
    }
  }

  void _onJobEvent(JobEvent event) {
    // 重连重放同一事件不重复处理（提示和重拉都已做过）
    if (_isDuplicate(event)) return;

    final staffId = _myStaffId?.call();
    final mine = _myJobIds.contains(event.jobId);
    // 事件归属我：载荷带 assigneeId 时严格比对；不带时无法判归属，按「可能是我」处理
    final forMe =
        staffId == null || event.assigneeId == null || event.assigneeId == staffId;
    final assignedToMe = staffId != null && event.assigneeId == staffId;

    var noticeType = switch (event.type) {
      'job.created' => forMe ? 'job.created' : null,
      'job.updated' => mine
          ? (forMe ? 'job.updated' : 'job.reassigned')
          // 不在我列表但指派给我 = 后台刚派给我的单
          : (assignedToMe ? 'job.created' : null),
      // §9 事件带 from/toAssigneeId：转出给我=新单提示，我的单转给别人=转派
      // 提示，与我无关不提示；缺字段的异常载荷退回 assigneeId（=新负责人）启发式
      'job.reassigned' =>
        event.fromAssigneeId != null || event.toAssigneeId != null
            ? (event.toAssigneeId == staffId
                  ? 'job.created'
                  : (event.fromAssigneeId == staffId ? 'job.reassigned' : null))
            : (assignedToMe
                  ? 'job.created'
                  : (mine && !forMe ? 'job.reassigned' : null)),
      'job.cancelled' || 'job.deleted' =>
        (mine || assignedToMe) ? 'job.cancelled' : null,
      'job.completed' => (mine || assignedToMe) ? 'job.completed' : null,
      'job.reopened' => (mine || assignedToMe) ? 'job.reopened' : null,
      _ => null,
    };

    // 自己刚做的写操作（出发/到场/完工）会被服务端广播回来，
    // 不给自己弹「内容已变更/已完成」提示
    if ((noticeType == 'job.updated' || noticeType == 'job.completed') &&
        mine &&
        _isRecentLocalOp?.call(event.jobId) == true) {
      noticeType = null;
    }

    // 列表以服务端为准，全部 job.* 事件都触发重拉（repo 侧有防抖兜底）
    _jobs.add(const TodayJobsSyncRequested());

    if (noticeType == null) return;
    emit(
      NotificationsState(
        lastMessage: state.lastMessage,
        lastSeenAt: DateTime.now(),
        lastJobEvent: JobEvent(
          type: noticeType,
          jobId: event.jobId,
          jobNo: event.jobNo,
          assigneeId: event.assigneeId,
          fromAssigneeId: event.fromAssigneeId,
          toAssigneeId: event.toAssigneeId,
          id: event.id,
          time: event.time,
        ),
      ),
    );
  }

  void _dispatch(PushMessage m) {
    _logger.info('push.received', {
      'type': m.type.name,
      'jobId': m.jobId,
      'traceId': m.traceId,
    });
    switch (m.type) {
      case PushType.jobUpdated:
      case PushType.jobReassigned:
      case PushType.jobRemoved:
        _jobs.add(const TodayJobsSyncRequested());
      case PushType.unknown:
        break;
    }
    emit(NotificationsState(
      lastMessage: m,
      lastSeenAt: DateTime.now(),
      lastJobEvent: state.lastJobEvent,
    ));
  }

  @override
  Future<void> close() async {
    await _jobSub?.cancel();
    await _jobsSub?.cancel();
    await _sub.cancel();
    return super.close();
  }
}
