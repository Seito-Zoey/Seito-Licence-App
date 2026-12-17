import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// 最小复现：/job/:id 顶级子树 + 内嵌 ShellRoute（与 router.dart 同构）。
/// 验证从 detail → 深层 ShellRoute 页一路 pop 能否回到 '/'。
Widget _page(String name) => Scaffold(body: Text(name));

GoRouter _router() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (_, _) => _page('home')),
    GoRoute(
      path: '/job/:id',
      builder: (_, _) => _page('detail'),
      routes: [
        GoRoute(path: 'shop', builder: (_, _) => _page('shop')),
        ShellRoute(
          builder: (_, _, child) => Scaffold(body: child),
          routes: [
            GoRoute(
              path: 'repair',
              builder: (_, _) => _page('repair'),
              routes: [
                GoRoute(
                  path: 'hw/:hwId',
                  builder: (_, _) => _page('hw'),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);

void main() {
  testWidgets('detail → hw → 逐级 pop 回到 home', (tester) async {
    final router = _router();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    final root = router.routerDelegate.navigatorKey.currentContext!;
    root.push('/job/J1');
    await tester.pumpAndSettle();
    expect(find.text('detail'), findsOneWidget);

    root.push('/job/J1/shop');
    await tester.pumpAndSettle();
    expect(find.text('shop'), findsOneWidget);

    root.push('/job/J1/repair');
    await tester.pumpAndSettle();
    expect(find.text('repair'), findsOneWidget);

    root.push('/job/J1/repair/hw/H1');
    await tester.pumpAndSettle();
    expect(find.text('hw'), findsOneWidget);

    // hw → repair：嵌套 navigator 有 2 页，pop 退一页
    root.pop();
    await tester.pumpAndSettle();
    expect(find.text('repair'), findsOneWidget);

    // repair → shop：嵌套 navigator 只剩 1 页，应退外层路由
    root.pop();
    await tester.pumpAndSettle();
    expect(find.text('shop'), findsOneWidget);

    root.pop();
    await tester.pumpAndSettle();
    expect(find.text('detail'), findsOneWidget);

    root.pop();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
}
