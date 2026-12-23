import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/logging/app_logger.dart';
import '../../today_jobs/domain/entities/job.dart';
import '../../today_jobs/domain/repositories/jobs_repository.dart';
import '../bloc/arrival_bloc.dart';
import '../bloc/geofence_cubit.dart';
import '../domain/repositories/position_source.dart';
import 'arrival_view.dart';

/// P06 到店确认：GeofenceCubit（距离派生）+ ArrivalBloc（到达流转）。
class ArrivalPage extends StatelessWidget {
  const ArrivalPage({super.key, required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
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
            ),
          ),
      ],
      child: const ArrivalView(),
    );
  }
}
