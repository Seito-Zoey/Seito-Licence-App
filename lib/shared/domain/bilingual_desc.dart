import 'package:equatable/equatable.dart';

/// Licence 字典表双语描述对（mn_department/mn_position/li_* 等通用构型：
/// `desc1` 英文、`desc2` 中文）。实体同时携带两者，UI 按当前界面语言选取。
/// 纯 Dart（domain 可用）：取文案传 `Localizations.localeOf(context).languageCode`。
class BilingualDesc extends Equatable {
  const BilingualDesc({required this.desc1, required this.desc2});

  /// 英文描述（desc1）。
  final String desc1;

  /// 中文描述（desc2）。
  final String desc2;

  /// 按界面语言取文案：`zh`（繁/简同用 desc2，字库字形由系统处理）→ desc2，
  /// 其他语言 → desc1；一侧为空时回退另一侧，两侧皆空回退空串。
  String forLanguage(String languageCode) {
    final zh = desc2.isNotEmpty ? desc2 : desc1;
    final en = desc1.isNotEmpty ? desc1 : desc2;
    return languageCode == 'zh' ? zh : en;
  }

  @override
  List<Object?> get props => [desc1, desc2];
}
