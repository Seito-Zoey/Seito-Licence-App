import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/arrival/data/geolocator_position_source.dart';
import '../features/arrival/domain/repositories/position_source.dart';
import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/bloc/auth_event.dart';
import '../features/auth/data/repositories/fake_auth_repository.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/delivery/data/repositories/fake_delivery_repository.dart';
import '../features/delivery/domain/repositories/delivery_repository.dart';
import '../features/notifications/bloc/notifications_cubit.dart';
import '../features/notifications/data/noop_push_gateway.dart';
import '../features/notifications/domain/repositories/push_gateway.dart';
import '../features/repair/data/stores/in_memory_draft_store.dart';
import '../features/repair/domain/repositories/draft_store.dart';
import '../features/shop/data/repositories/fake_shop_repository.dart';
import '../features/shop/domain/repositories/shop_repository.dart';
import '../features/sync/bloc/sync_bloc.dart';
import '../features/sync/data/in_memory_outbox_store.dart';
import '../features/sync/domain/repositories/outbox_store.dart';
import '../features/today_jobs/bloc/today_jobs_bloc.dart';
import '../features/today_jobs/bloc/today_jobs_event.dart';
import '../features/today_jobs/data/repositories/api_jobs_repository.dart';
import '../features/today_jobs/domain/repositories/jobs_repository.dart';
import '../shared/logging/app_logger.dart';
import '../shared/network/api_client.dart';
import '../shared/network/job_event_gateway.dart';

/// 装配入口：Repository → UseCase → 全局 Bloc。
/// MOCK 仓库在接入真实接口时换成 Http/Drift 实现（见各 fake 文件头）。
class AppDependencies extends StatelessWidget {
  const AppDependencies({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const logger = DevAppLogger();
    // TODO(frontend): tokenProvider 接 secure_storage 里的 session
    final apiClient = ApiClient(
      tokenProvider: () async => null,
      logger: logger,
    );

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AppLogger>.value(value: logger),
        RepositoryProvider<ApiClient>.value(value: apiClient),
        RepositoryProvider<JobEventSource>(
          create: (_) => JobEventGateway()..connect(),
          dispose: (gateway) => gateway.dispose(),
        ),
        RepositoryProvider<AuthRepository>(
          // ignore: deprecated_member_use
          create: (_) => FakeAuthRepository(),
        ),
        RepositoryProvider<JobsRepository>(
          create: (context) => ApiJobsRepository(
            context.read<ApiClient>(),
            eventSource: context.read<JobEventSource>(),
          ),
        ),
        RepositoryProvider<PositionSource>(
          create: (_) => const GeolocatorPositionSource(),
        ),
        RepositoryProvider<ShopRepository>(
          // ignore: deprecated_member_use
          create: (_) => FakeShopRepository(),
        ),
        RepositoryProvider<DraftStore>(create: (_) => InMemoryDraftStore()),
        RepositoryProvider<DeliveryRepository>(
          // ignore: deprecated_member_use
          create: (_) => FakeDeliveryRepository(),
        ),
        // TODO(ops): flutterfire configure 生成 firebase_options.dart、
        // main() 调 Firebase.initializeApp 后改注 FcmPushGateway；
        // 内地 Android 预留学生商通道 UniPushGateway（docs/01 §7）。
        RepositoryProvider<PushGateway>(create: (_) => NoopPushGateway()),
        RepositoryProvider<OutboxStore>(create: (_) => InMemoryOutboxStore()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => AuthBloc(
              authRepository: context.read<AuthRepository>(),
              logger: logger,
            )..add(const AuthStarted()),
          ),
          BlocProvider(
            create: (context) => TodayJobsBloc(
              jobsRepository: context.read<JobsRepository>(),
              logger: logger,
            )..add(const TodayJobsStarted()),
          ),
          BlocProvider(
            create: (context) => NotificationsCubit(
              gateway: context.read<PushGateway>(),
              todayJobsBloc: context.read<TodayJobsBloc>(),
              jobEvents: context.read<JobEventSource>(),
              logger: logger,
            ),
          ),
          BlocProvider(
            create: (context) => SyncBloc(
              outbox: context.read<OutboxStore>(),
              apiClient: context.read<ApiClient>(),
              logger: logger,
            )..add(const SyncStarted()),
          ),
        ],
        child: child,
      ),
    );
  }
}
