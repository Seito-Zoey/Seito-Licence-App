import 'package:equatable/equatable.dart';

/// 登录员工投影，字段与 POST /auth/otp/verify 的 `staff` 对齐
/// （app-api-guide-new.md §1.3）：`staffId`、`name`、`nameEn`、`position`。
/// 服务端同时下发 `initials`，与本地 [initials] 计算规则一致，直接使用本地计算。
class Staff extends Equatable {
  const Staff({
    required this.code,
    required this.name1,
    required this.name2,
    required this.position,
  });

  /// 员工编号（7 位纯数字，保留前导零）。
  final String code;

  /// 中文姓名（顶栏显示名）。
  final String name1;

  /// 英文姓名。
  final String name2;

  /// 职位（服务端直接下发文案，非字典码）。
  final String position;

  /// 账户菜单头像缩写：取 name2 各词首字母（至多 2 个），无英文名回退 name1 首字。
  String get initials {
    final parts = name2.trim().split(RegExp(r'\s+'));
    final letters = parts
        .where((p) => p.isNotEmpty)
        .map((p) => p[0])
        .take(2)
        .join();
    return letters.isNotEmpty ? letters : (name1.isEmpty ? '?' : name1[0]);
  }

  @override
  List<Object?> get props => [code, name1, name2, position];
}
