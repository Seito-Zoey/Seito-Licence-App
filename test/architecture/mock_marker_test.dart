import 'dart:io';

import 'package:test/test.dart';

/// Mock 仓库守卫：`fake_*_repository.dart` 文件头必须含 `MOCK DATA` 标记，
/// 保证接入真实接口时能一眼识别替换点。
void main() {
  test('fake repositories carry MOCK DATA marker', () {
    final libDir = Directory('lib');
    final violations = <String>[];

    for (final file in libDir.listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final name = file.uri.pathSegments.last;
      if (!name.startsWith('fake_') || !name.endsWith('_repository.dart')) {
        continue;
      }
      final head = file.readAsLinesSync().take(5).join('\n');
      if (!head.contains('MOCK DATA')) {
        violations.add(file.path);
      }
    }

    expect(violations, isEmpty,
        reason: 'fake_*_repository.dart 文件头缺少 MOCK DATA 标记：\n'
            '${violations.join('\n')}');
  });
}
