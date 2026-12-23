import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/logging/app_logger.dart';
import '../../../shared/network/job_event_gateway.dart';
import '../../arrival/domain/repositories/position_source.dart';
import '../../shop/domain/repositories/shop_repository.dart';
import '../../shop/domain/usecases/resolve_job_shop_location.dart';
import '../../today_jobs/data/repositories/api_jobs_repository.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../today_jobs/domain/repositories/jobs_repository.dart';
import '../bloc/job_detail_bloc.dart';
import 'job_detail_view.dart';

/// P05 页面装配：先补门店坐标（§7.2.1 location 接口）再建 Bloc，
/// View 只消费状态。坐标解析失败/超时按原 job 进免围栏降级。
class JobDetailPage extends StatefulWidget {
  const JobDetailPage({super.key, required this.job});

  final Job job;

  @override
  State<JobDetailPage> createState() => _JobDetailPageState();
}

class _JobDetailPageState extends State<JobDetailPage> {
  Future<Job>? _resolved;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolved ??= ResolveJobShopLocation(
      context.read<ShopRepository>(),
      logger: context.read<AppLogger>(),
    )(widget.job);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Job>(
      future: _resolved,
      builder: (context, snap) {
        final job = snap.data;
        if (job == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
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
      },
    );
  }
}
