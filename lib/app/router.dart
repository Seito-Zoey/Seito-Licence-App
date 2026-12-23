import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/arrival/views/arrival_page.dart';
import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/bloc/auth_state.dart';
import '../features/auth/domain/entities/session.dart';
import '../features/auth/views/otp_login_page.dart';
import '../features/auth/views/session_expired_page.dart';
import '../shared/logging/app_logger.dart';
import '../features/delivery/views/delivery_page.dart';
import '../features/job_detail/views/job_detail_page.dart';
import '../features/orders/domain/entities/repair_sheet.dart';
import '../features/orders/views/order_sheet_page.dart';
import '../features/orders/views/orders_page.dart';
import '../features/repair/bloc/repair_draft_bloc.dart';
import '../features/repair/bloc/repair_draft_event.dart';
import '../features/repair/domain/repositories/draft_store.dart';
import '../features/repair/views/add_hardware_page.dart';
import '../features/repair/views/hardware_work_page.dart';
import '../features/repair/views/repair_page.dart';
import '../features/signature/views/preview_page.dart';
import '../features/signature/views/signature_page.dart';
import '../features/shop/domain/entities/hardware.dart';
import '../features/shop/views/parts_search_page.dart';
import '../features/shop/views/repair_record_page.dart';
import '../features/shop/views/shop_page.dart';
import '../features/shop/views/shop_records_page.dart';
import '../features/shop/views/sn_search_page.dart';
import '../features/today_jobs/domain/entities/job.dart';
import '../features/today_jobs/views/today_jobs_page.dart';
import 'home_shell.dart';

/// 路由表 + 登录守卫：Auth 状态变化即时重定向。
/// - 未登录 → /login；互踢/02:00 → /session-expired；已登录离开登录页 → /
final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// 根 Navigator：app 级弹窗（高德隐私授权等）经它取 context。
GlobalKey<NavigatorState> get rootNavigatorKey => _rootNavigatorKey;

GoRouter createRouter(AuthBloc authBloc) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: _BlocStreamListenable(authBloc.stream),
    redirect: (context, state) {
      final auth = authBloc.state;
      final loc = state.matchedLocation;
      final onAuthPage =
          loc.startsWith('/login') || loc.startsWith('/session-expired');

      return switch (auth) {
        AuthAuthenticated() => onAuthPage ? '/' : null,
        AuthSessionEnded(:final reason) =>
          '/session-expired?reason=${reason.name}',
        AuthUnauthenticated() ||
        AuthSubmitFailure() => onAuthPage ? null : '/login',
        _ => onAuthPage ? null : '/login',
      };
    },
    routes: [
      GoRoute(
        // 默认登录方式即邮箱验证码（Microsoft 入口暂下线，login_page 保留待恢复）
        path: '/login',
        builder: (_, _) => const OtpLoginPage(),
        routes: [GoRoute(path: 'otp', redirect: (_, _) => '/login')],
      ),
      GoRoute(
        path: '/session-expired',
        builder: (_, state) => SessionExpiredPage(
          reason: switch (state.uri.queryParameters['reason']) {
            'kicked' => SessionEndReason.kicked,
            _ => SessionEndReason.expired,
          },
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const TodayJobsPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/orders',
                builder: (_, _) => const OrdersPage(),
                routes: [
                  // P26 唯读详情：分支内 push，保留底部 tab
                  GoRoute(
                    path: 'sheet/:sheetNo',
                    builder: (_, state) =>
                        OrderSheetPage(sheet: state.extra as RepairSheet),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // 整棵工单子树是顶级路由：天然在根 navigator 全屏渲染、不带底部 tab。
      // 注意：不要嵌进 shell 分支再加 parentNavigatorKey——
      // go_router 17.x 下这种结构的子路由 push 会被静默吞掉。
      GoRoute(
        path: '/job/:id',
        builder: (_, state) => JobDetailPage(job: state.extra as Job),
        routes: [
          GoRoute(
            path: 'arrive',
            builder: (_, state) => ArrivalPage(job: state.extra as Job),
          ),
          // P12-19 维修子树：ShellRoute 共享同一个 RepairDraftBloc
          ShellRoute(
            builder: (context, state, child) => BlocProvider(
              create: (context) => RepairDraftBloc(
                jobId: state.pathParameters['id']!,
                draftStore: context.read<DraftStore>(),
                logger: context.read<AppLogger>(),
              )..add(const RepairDraftStarted()),
              child: child,
            ),
            routes: [
              GoRoute(
                path: 'repair',
                builder: (_, state) => RepairPage(job: state.extra as Job),
                routes: [
                  GoRoute(
                    path: 'add',
                    builder: (_, state) =>
                        AddHardwarePage(job: state.extra as Job),
                  ),
                  GoRoute(
                    path: 'hw/:hwId',
                    builder: (_, state) => HardwareWorkPage(
                      jobId: state.pathParameters['id']!,
                      hardwareLocalId: state.pathParameters['hwId']!,
                    ),
                  ),
                  GoRoute(
                    path: 'preview',
                    builder: (_, state) => PreviewPage(job: state.extra as Job),
                  ),
                  GoRoute(
                    path: 'sign',
                    builder: (_, state) =>
                        SignaturePage(job: state.extra as Job),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: 'shop',
            builder: (_, state) => ShopPage(job: state.extra as Job),
            routes: [
              GoRoute(
                path: 'sn',
                // extra 可带 ShopHardware → 硬件记录页（P07 硬件卡进入）
                builder: (_, state) => SnSearchPage(
                  jobId: state.pathParameters['id'],
                  hardware: state.extra as ShopHardware?,
                ),
              ),
              GoRoute(
                path: 'parts',
                // extra 可带 ShopHardware → 该型号合用零件（P07 硬件卡进入）
                builder: (_, state) =>
                    PartsSearchPage(hardware: state.extra as ShopHardware?),
              ),
              GoRoute(
                path: 'records',
                builder: (_, state) {
                  final job = state.extra as Job;
                  return ShopRecordsPage(
                    shopCode: job.shopCode ?? job.jobId,
                    jobId: state.pathParameters['id'],
                  );
                },
              ),
              GoRoute(
                path: 'record/:recordId',
                builder: (_, state) => RepairRecordPage(
                  recordId: state.pathParameters['recordId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'delivery',
            builder: (_, state) => DeliveryPage(job: state.extra as Job),
          ),
        ],
      ),
    ],
  );
}

/// go_router 的 refreshListenable 只认 Listenable；把 Bloc stream 桥接过来。
class _BlocStreamListenable extends ChangeNotifier {
  _BlocStreamListenable(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
