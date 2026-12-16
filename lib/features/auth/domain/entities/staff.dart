import 'package:equatable/equatable.dart';

import '../../../../shared/domain/bilingual_desc.dart';

/// 登录员工投影，字段与 `mn_staff` 对齐（docs/LIC.xml ~line 463）：
/// `code char(7)` 主键、`name1`/`name2` 中英文名、`dept`/`post char(3)` 部门/职位码、`email`。
/// `dept`/`post` 字典分别为 `mn_department`/`mn_position`（code → desc1 英/desc2 中）；
/// 后端 join 后随 session 下发双语 `deptDesc`/`postDesc`（desc1+desc2 都带，
/// UI 按界面语言选取），缺省时 UI 回退显示原码。
class Staff extends Equatable {
  const Staff({
    required this.code,
    required this.name1,
    required this.name2,
    required this.dept,
    required this.post,
    required this.email,
    this.deptDesc,
    this.postDesc,
  });

  /// mn_staff.code：7 位员工编号（不足前缀补零）。
  final String code;

  /// mn_staff.name1：中文姓名（顶栏显示名）。
  final String name1;

  /// mn_staff.name2：英文姓名。
  final String name2;

  /// mn_staff.dept：部门码 char(3)。
  final String dept;

  /// mn_staff.post：职位码 char(3)。
  final String post;

  /// mn_staff.email：OTP 投递地址。
  final String email;

  /// mn_department 的 desc1+desc2 双语对；null 时 UI 显示 `dept` 原码。
  final BilingualDesc? deptDesc;

  /// mn_position 的 desc1+desc2 双语对；null 时 UI 显示 `post` 原码。
  final BilingualDesc? postDesc;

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
  List<Object?> get props => [
    code,
    name1,
    name2,
    dept,
    post,
    email,
    deptDesc,
    postDesc,
  ];
}
