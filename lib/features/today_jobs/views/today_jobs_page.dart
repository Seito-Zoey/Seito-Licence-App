import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/widgets/failure_snack_bar.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../notifications/bloc/notifications_cubit.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/account_actions.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../bloc/today_jobs_bloc.dart';
import '../bloc/today_jobs_event.dart';
import '../bloc/today_jobs_state.dart';
import '../domain/entities/job_status.dart';
import 'today_jobs_view.dart';

/// P04 页面装配：Bloc → View；失败/空态在这里分支。
class TodayJobsPage extends StatefulWidget {
  const TodayJobsPage({super.key});

  @override
  State<TodayJobsPage> createState() => _TodayJobsPageState();
}

class _TodayJobsPageState extends State<TodayJobsPage> {
  StreamSubscription<NotificationsState>? _eventSub;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 提示由 NotificationsCubit 编排，页面只消费状态
    _eventSub ??= context.read<NotificationsCubit>().stream.listen((state) {
      final event = state.lastJobEvent;
      if (event == null || !mounted) return;
      final l10n = context.l10n;
      final text = switch (event.type) {
        'job.created' => l10n.jobEventCreated(event.jobNo),
        'job.updated' => l10n.jobEventUpdated(event.jobNo),
        'job.cancelled' => l10n.jobEventCancelled(event.jobNo),
        'job.reassigned' => l10n.jobEventReassigned(event.jobNo),
        'job.completed' => l10n.jobEventCompleted(event.jobNo),
        'job.reopened' => l10n.jobEventReopened(event.jobNo),
        _ => null,
      };
      if (text == null) return;
      // 不 hideCurrentSnackBar：多条事件按顺序排队展示
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text)),
      );
    });
  }

  @override
  void dispose() {
    _eventSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 头部栏挂在页面层：加载失败/加载中只占 body 内容，不能整屏盖掉 AppBar
    return Scaffold(
      appBar: CommonAppBar(
        title: context.l10n.appName,
        showBack: false,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: Insets.sm),
            child: AccountActions(),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<TodayJobsBloc, TodayJobsState>(
      listenWhen: (p, c) =>
          c is TodayJobsLoadSuccess && c.failure != null && p != c,
      listener: (context, state) {
        final failure = (state as TodayJobsLoadSuccess).failure!;
        showFailureSnackBar(context, failure);
      },
      builder: (context, state) => switch (state) {
        TodayJobsInitial() || TodayJobsLoadInProgress() => const _Loading(),
        TodayJobsLoadFailure(:final failure) => _Failure(failure: failure),
        TodayJobsLoadSuccess(
          :final jobs,
          :final stats,
          :final syncedAt,
          :final isSyncing,
          :final pendingUploads,
        ) =>
          TodayJobsView(
            jobs: jobs,
            stats: stats,
            syncedAt: syncedAt,
            isSyncing: isSyncing,
            pendingUploads: pendingUploads,
            onSync: () => context.read<TodayJobsBloc>().add(
              const TodayJobsSyncRequested(),
            ),
            onRefresh: () async {
              final bloc = context.read<TodayJobsBloc>();
              final done = bloc.stream.firstWhere(
                (s) => s is TodayJobsLoadSuccess && !s.isSyncing,
              );
              bloc.add(const TodayJobsSyncRequested());
              await done.timeout(
                const Duration(seconds: 15),
                onTimeout: () => bloc.state,
              );
            },
            onJobTap: (job) =>
                // PRD 6.3：已完成工單 → 發送維修單；其餘 → 工單詳情
                job.myStatus == JobStatus.completed
                ? context.push('/job/${job.jobId}/delivery', extra: job)
                : context.push('/job/${job.jobId}', extra: job),
          ),
      },
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator.adaptive());
}

class _Failure extends StatelessWidget {
  const _Failure({required this.failure});

  final Failure failure;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.messageForFailure(failure),
            style: TextStyle(color: colors.textRegular),
          ),
          const SizedBox(height: Insets.lg),
          OutlinedButton(
            onPressed: () =>
                context.read<TodayJobsBloc>().add(const TodayJobsStarted()),
            child: Text(context.l10n.btnRetry),
          ),
        ],
      ),
    );
  }
}
