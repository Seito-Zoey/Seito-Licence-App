import 'package:equatable/equatable.dart';

import 'staff.dart';

/// 会话结束原因：互踢 / 自然过期。驱动路由去失效页。
enum SessionEndReason { kicked, expired }

class Session extends Equatable {
  const Session({
    required this.accessToken,
    required this.expiresAt,
    required this.staff,
  });

  /// OTP 验签返回的 Bearer token（app-api-guide §1.3）。
  final String accessToken;

  /// 服务端签发有效期 24h（会话存数据库，服务端重启不失效）；
  /// 到期本地也直接判失效。
  final DateTime expiresAt;
  final Staff staff;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  @override
  List<Object?> get props => [accessToken, expiresAt, staff];
}
