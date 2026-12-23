import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/logging/app_logger.dart';
import '../../../shared/network/job_event_gateway.dart';
import '../../arrival/domain/repositories/position_source.dart';
import '../../today_jobs/data/repositories/api_jobs_repository.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../today_jobs/domain/repositories/jobs_repository.dart';
import '../bloc/job_detail_bloc.dart';
import 'job_detail_view.dart';

/// P05 页面装配：注入仓库建 Bloc，View 只消费状态。
class JobDetailPage extends StatelessWidget {
  const JobDetailPage({super.key, required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => JobDetailBloc(
        job: job,
        jobsRepository: context.read<JobsRepository>(),
        // WS 事件修正详情页快照（Web 改内容/删单/转派时重拉或退出）
        jobEvents: context.read<JobEventSource>(),
        // reassigned 归属判断；非 Api 仓库无 staffId → null 不过滤
        myStaffId: () {
          final repo = context.read<JobsRepository>();
          return repo is ApiJobsRepository ? repo.staffId : null;
        },
        // depart 时上送出发坐标（后端预留字段）
        positionSource: context.read<PositionSource>(),
        logger: context.read<AppLogger>(),
      ),
      child: const JobDetailView(),
    );
  }
}
