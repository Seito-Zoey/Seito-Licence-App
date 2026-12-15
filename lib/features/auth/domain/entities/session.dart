import 'package:equatable/equatable.dart';

import 'staff.dart';

/// 会话结束原因：互踢 / 02:00 到期。驱动路由去 P02/P03 失效页。
enum SessionEndReason { kicked, expired0200 }

class Session extends Equatable {
  const Session({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.staff,
  });

  final String accessToken;
  final String refreshToken;

  /// 服务端签发恒为次日 02:00（HKT）；到期本地也直接判失效。
  final DateTime expiresAt;
  final Staff staff;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  @override
  List<Object?> get props => [accessToken, expiresAt, staff];
}
