import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/logging/app_logger.dart';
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
        logger: context.read<AppLogger>(),
      ),
      child: const JobDetailView(),
    );
  }
}
