import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/screens and lib/core/widgets use AppPalette tokens instead of hardcoded colors', () {
    final targetDirs = [
      Directory('lib/screens'),
      Directory('lib/core/widgets'),
    ];

    final forbiddenTokens = [
      'Color(0x',
      'Colors.white',
      'Colors.black',
      'Colors.white70',
      'AppColors.deepEmerald',
      'AppColors.textMuted',
      'AppColors.darkInk',
      'AppColors.surfaceSubtle',
      'AppColors.borderLight',
      'AppColors.mutedGold',
    ];

    final violations = <String>[];

    for (final dir in targetDirs) {
      expect(dir.existsSync(), isTrue, reason: '${dir.path} must exist');
      final dartFiles = dir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList();

      for (final file in dartFiles) {
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          final prevLine = i > 0 ? lines[i - 1] : '';
          final hasBrandException =
              line.contains('// brand-surface') || prevLine.contains('// brand-surface');
          if (hasBrandException) continue;

          for (final token in forbiddenTokens) {
            if (line.contains(token)) {
              violations.add('${file.path}:${i + 1} [$token]: ${line.trim()}');
              break;
            }
          }
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Found hardcoded colors without // brand-surface marker:\n${violations.join('\n')}',
    );
  });
}
