import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/logging/app_logger.dart';
import '../../../shared/network/job_event_gateway.dart';
import '../../today_jobs/bloc/today_jobs_bloc.dart';
import '../../today_jobs/bloc/today_jobs_event.dart';
import '../domain/entities/push_message.dart';
import '../domain/repositories/push_gateway.dart';

/// 推送分发态：最近一条业务消息（view 消费做 SnackBar/角标）。
final class NotificationsState extends Equatable {
  const NotificationsState({
    this.lastMessage,
    this.lastSeenAt,
    this.lastCreatedJobNo,
  });

  final PushMessage? lastMessage;
  final DateTime? lastSeenAt;

  /// 最近一条「新工单」的 jobNo（view 消费做 SnackBar）
  final String? lastCreatedJobNo;

  @override
  List<Object?> get props => [lastMessage, lastSeenAt, lastCreatedJobNo];
}

/// 推送 → 领域事件分发：job.* 消息统一转 TodayJobsBloc 重拉，
/// 由本地库变更驱动列表更新（offline-first：推送只当「提示有新数据」）。
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({
    required PushGateway gateway,
    required TodayJobsBloc todayJobsBloc,
    JobEventSource? jobEvents,
    AppLogger? logger,
  }) : _gateway = gateway,
       _jobs = todayJobsBloc,
       _logger = logger ?? const DevAppLogger(),
       super(const NotificationsState()) {
    _sub = _gateway.messages.listen(_dispatch);
    // WebSocket 新工单 → 提示（列表刷新由 repository 负责）
    _jobSub = jobEvents?.events.listen((event) {
      if (event.type == 'job.created') {
        // 重连重放同一事件时不重复提示
        if (state.lastCreatedJobNo == event.jobNo) return;
        emit(
          NotificationsState(
            lastMessage: state.lastMessage,
            lastSeenAt: DateTime.now(),
            lastCreatedJobNo: event.jobNo,
          ),
        );
        return;
      }

      // 编辑/删除/转派：列表以服务端为准，重新拉取
      if (event.type == 'job.updated' ||
          event.type == 'job.deleted' ||
          event.type == 'job.reassigned') {
        _jobs.add(const TodayJobsSyncRequested());
      }
    });
  }

  final PushGateway _gateway;
  final TodayJobsBloc _jobs;
  final AppLogger _logger;
  late final StreamSubscription<PushMessage> _sub;
  StreamSubscription<JobEvent>? _jobSub;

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
    emit(NotificationsState(lastMessage: m, lastSeenAt: DateTime.now()));
  }

  @override
  Future<void> close() async {
    await _jobSub?.cancel();
    _sub.cancel();
    return super.close();
  }
}
