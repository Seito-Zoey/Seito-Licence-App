import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/error/failure.dart';
import '../../../shared/l10n/failure_l10n.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../../../shared/widgets/failure_snack_bar.dart';
import '../../../shared/l10n/l10n_x.dart';
import '../../notifications/bloc/notifications_cubit.dart';
import '../../../shared/theme/app_theme_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../bloc/today_jobs_bloc.dart';
import '../bloc/today_jobs_event.dart';
import '../bloc/today_jobs_state.dart';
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
      final jobNo = state.lastCreatedJobNo;
      if (jobNo == null || !mounted) return;
      // 不 hideCurrentSnackBar：多条新单按顺序排队展示
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.jobEventCreated(jobNo))),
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
    return BlocConsumer<TodayJobsBloc, TodayJobsState>(
      listenWhen: (p, c) =>
          c is TodayJobsLoadSuccess && c.failure != null && p != c,
      listener: (context, state) {
        final failure = (state as TodayJobsLoadSuccess).failure!;
        showFailureSnackBar(context, failure);
      },
      builder: (context, state) => Scaffold(
        appBar: const AppTopBar(),
        body: switch (state) {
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
              onJobTap: (job) => context.push('/job/${job.jobId}', extra: job),
            ),
        },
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
