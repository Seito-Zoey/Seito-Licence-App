import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../shared/logging/app_logger.dart';
import '../../today_jobs/bloc/today_jobs_bloc.dart';
import '../../today_jobs/bloc/today_jobs_event.dart';
import '../domain/entities/push_message.dart';
import '../domain/repositories/push_gateway.dart';

/// 推送分发态：最近一条业务消息（view 消费做 SnackBar/角标）。
final class NotificationsState extends Equatable {
  const NotificationsState({this.lastMessage, this.lastSeenAt});

  final PushMessage? lastMessage;
  final DateTime? lastSeenAt;

  @override
  List<Object?> get props => [lastMessage, lastSeenAt];
}

/// 推送 → 领域事件分发：job.* 消息统一转 TodayJobsBloc 重拉，
/// 由本地库变更驱动列表更新（offline-first：推送只当「提示有新数据」）。
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({
    required PushGateway gateway,
    required TodayJobsBloc todayJobsBloc,
    AppLogger? logger,
  }) : _gateway = gateway,
       _jobs = todayJobsBloc,
       _logger = logger ?? const DevAppLogger(),
       super(const NotificationsState()) {
    _sub = _gateway.messages.listen(_dispatch);
  }

  final PushGateway _gateway;
  final TodayJobsBloc _jobs;
  final AppLogger _logger;
  late final StreamSubscription<PushMessage> _sub;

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
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
