import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/logging/app_logger.dart';
import '../../shop/domain/repositories/shop_repository.dart';
import '../../shop/domain/usecases/resolve_job_shop_location.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../today_jobs/domain/repositories/jobs_repository.dart';
import '../bloc/arrival_bloc.dart';
import '../bloc/device_position_cubit.dart';
import '../bloc/geofence_cubit.dart';
import '../domain/repositories/position_source.dart';
import 'arrival_view.dart';

/// P06 到店确认：坐标已 verified 的直接渲染；未 verified 的先经
/// §7.2.1 校验再建 GeofenceCubit + ArrivalBloc（3s 封顶）；
/// 坐标缺失时 GeofenceCubit 不挂载，落到免围栏降级模式。
class ArrivalPage extends StatefulWidget {
  const ArrivalPage({super.key, required this.job});

  final Job job;

  @override
  State<ArrivalPage> createState() => _ArrivalPageState();
}

class _ArrivalPageState extends State<ArrivalPage> {
  Future<Job>? _resolved;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 与 JobDetailPage 同口径：verified / 无 shopCode 不再等 /location，
    // 否则整页白屏等一次网络请求
    _resolved ??=
        widget.job.shopCoordsVerified || widget.job.shopCode == null
        ? Future.value(widget.job)
        : ResolveJobShopLocation(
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
        return MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (context) => ArrivalBloc(
                job: job,
                jobsRepository: context.read<JobsRepository>(),
                // 免围栏模式（门店无坐标）下由 Bloc 现取到场定位
                positionSource: context.read<PositionSource>(),
                logger: context.read<AppLogger>(),
              ),
            ),
            if (job.shopLat != null && job.shopLng != null)
              BlocProvider(
                create: (context) => GeofenceCubit(
                  positionSource: context.read<PositionSource>(),
                  targetLat: job.shopLat!,
                  targetLng: job.shopLng!,
                  // 列表已持最新 fix：首帧距离与列表卡片一致，
                  // 自己的 watch 到数后接管
                  initialPosition: context.read<DevicePositionCubit>().state,
                ),
              ),
          ],
          child: const ArrivalView(),
        );
      },
    );
  }
}
