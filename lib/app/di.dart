import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/arrival/data/dev_fixed_position_source.dart';
import '../features/arrival/data/geolocator_position_source.dart';
import '../features/arrival/domain/repositories/position_source.dart';
import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/bloc/auth_event.dart';
import '../features/auth/data/repositories/api_auth_repository.dart';
import '../features/auth/data/repositories/fake_auth_repository.dart';
import '../features/auth/data/stores/secure_session_store.dart';
import '../features/auth/domain/entities/session.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/auth/domain/repositories/session_store.dart';
import '../features/delivery/data/repositories/fake_delivery_repository.dart';
import '../features/delivery/domain/repositories/delivery_repository.dart';
import '../features/notifications/bloc/notifications_cubit.dart';
import '../features/notifications/data/noop_push_gateway.dart';
import '../features/notifications/domain/repositories/push_gateway.dart';
import '../features/orders/data/repositories/fake_orders_repository.dart';
import '../features/orders/domain/repositories/orders_repository.dart';
import '../features/repair/data/stores/in_memory_draft_store.dart';
import '../features/repair/domain/repositories/draft_store.dart';
import '../features/shop/data/repositories/api_shop_repository.dart';
import '../features/shop/data/stores/in_memory_completed_records_store.dart';
import '../features/shop/domain/repositories/completed_records_store.dart';
import '../features/shop/domain/repositories/shop_repository.dart';
import '../features/sync/bloc/sync_bloc.dart';
import '../features/sync/data/in_memory_outbox_store.dart';
import '../features/sync/domain/repositories/outbox_store.dart';
import '../features/today_jobs/bloc/today_jobs_bloc.dart';
import '../features/today_jobs/bloc/today_jobs_event.dart';
import '../features/today_jobs/data/repositories/api_jobs_repository.dart';
import '../features/today_jobs/data/repositories/fake_jobs_repository.dart';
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
    // 会话存安全存储（Keychain/EncryptedSharedPreferences）；tokenProvider 每次请求现读，
    // 登出/被踢后立刻不再带旧 token。
    final sessionStore = SecureSessionStore(logger: logger);
    Future<String?> sessionToken() async =>
        (await sessionStore.read())?.accessToken;
    final apiClient = ApiClient(
      tokenProvider: sessionToken,
      logger: logger,
    );

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AppLogger>.value(value: logger),
        RepositoryProvider<ApiClient>.value(value: apiClient),
        RepositoryProvider<SessionStore>.value(value: sessionStore),
        RepositoryProvider<JobEventSource>(
          // 不在启动时连接：登录态建立后由 app.dart 的 AuthBloc 监听拉起，
          // 登出/会话结束断开（服务端全量广播，未登录连接是纯噪音）
          create: (_) => JobEventGateway(tokenProvider: sessionToken),
          dispose: (gateway) => gateway.dispose(),
        ),
        RepositoryProvider<AuthRepository>(
          // 默认真实后端（OTP）；--dart-define=MOCK_AUTH=true 回退假实现
          create: (context) => const bool.fromEnvironment('MOCK_AUTH')
              // ignore: deprecated_member_use
              ? FakeAuthRepository()
              : ApiAuthRepository(
                  context.read<ApiClient>(),
                  context.read<SessionStore>(),
                  logger: logger,
                ),
        ),
        // 默认真实后端；--dart-define=MOCK_JOBS=true 回退假数据。
        RepositoryProvider<JobsRepository>(
          create: (context) => const bool.fromEnvironment('MOCK_JOBS')
              ? FakeJobsRepository()
              : ApiJobsRepository(
                  context.read<ApiClient>(),
                  eventSource: context.read<JobEventSource>(),
                  logger: logger,
                ),
        ),
        RepositoryProvider<PositionSource>(
          // 开发调试：--dart-define=DEV_LAT=22.2988 --dart-define=DEV_LNG=114.1722
          // 注入固定定位（室内/无 GMS 设备验证距离围栏），不传走真定位。
          create: (_) {
            if (!const bool.fromEnvironment('DEV_POS')) {
              return GeolocatorPositionSource(logger: logger);
            }
            const lat = String.fromEnvironment('DEV_LAT');
            const lng = String.fromEnvironment('DEV_LNG');
            return DevFixedPositionSource(
              lat: double.tryParse(lat) ?? 0,
              lng: double.tryParse(lng) ?? 0,
            );
          },
        ),
        RepositoryProvider<CompletedRecordsStore>(
          create: (_) => InMemoryCompletedRecordsStore(),
        ),
        RepositoryProvider<ShopRepository>(
          create: (context) => ApiShopRepository(
            context.read<ApiClient>(),
            context.read<CompletedRecordsStore>(),
          ),
        ),
        RepositoryProvider<DraftStore>(create: (_) => InMemoryDraftStore()),
        RepositoryProvider<DeliveryRepository>(
          // ignore: deprecated_member_use
          create: (_) => FakeDeliveryRepository(),
        ),
        RepositoryProvider<OrdersRepository>(
          // ignore: deprecated_member_use
          create: (_) => FakeOrdersRepository(),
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
            create: (context) {
              final authBloc = AuthBloc(
                authRepository: context.read<AuthRepository>(),
                logger: logger,
              );
              // 401100 → 清本地会话回登录页；401101 互踢 / 401102 自然过期 → 失效页
              // （app-api-guide §1.3；OTP 的 401103-105 是 HTTP 400，不经过这里）
              apiClient.onUnauthorized = (code) => authBloc.add(
                switch (code) {
                  401101 => const AuthSessionInvalidated(SessionEndReason.kicked),
                  401102 => const AuthSessionInvalidated(
                    SessionEndReason.expired,
                  ),
                  _ => const AuthTokenRejected(),
                },
              );
              return authBloc..add(const AuthStarted());
            },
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
              // 事件归属过滤用；MOCK 仓库无 staffId，返回 null = 不过滤
              myStaffId: () {
                final repo = context.read<JobsRepository>();
                return repo is ApiJobsRepository ? repo.staffId : null;
              },
              // 本机刚写过的工单回推事件抑制（出发/到场等 → 服务端广播 job.updated）
              isRecentLocalOp: (jobId) {
                final repo = context.read<JobsRepository>();
                return repo is ApiJobsRepository && repo.isRecentLocalOp(jobId);
              },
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
