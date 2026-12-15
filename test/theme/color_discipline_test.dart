import 'dart:io';

import 'package:test/test.dart';

/// 颜色纪律：除 app_palette.dart 外，lib/ 下禁止出现 `Color(0x` 与 `Colors.`。
/// 新增色值一律进 palette，组件只认 context.appColors。
void main() {
  test('only app_palette.dart may contain raw colors', () {
    final libDir = Directory('lib');
    final violations = <String>[];
    // \b 防止误伤 AppThemeColors.light 这类类型名里的 "Colors."
    final pattern = RegExp(r'Color\(0x|\bColors\.[a-zA-Z]+');

    for (final file in libDir.listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      if (file.path.endsWith('app_palette.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (pattern.hasMatch(lines[i])) {
          violations.add('${file.path}:${i + 1}');
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: '原始色值只允许出现在 app_palette.dart：\n${violations.join('\n')}',
    );
  });
}
