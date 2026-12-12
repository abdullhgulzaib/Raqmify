import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/services/app_update_service.dart';

void main() {
  group('AppUpdateService semver comparison', () {
    test('detects newer major, minor, and patch versions', () {
      expect(AppUpdateService.isNewerVersion('1.1.2', '1.1.1'), isTrue);
      expect(AppUpdateService.isNewerVersion('v1.2.0', '1.1.1'), isTrue);
      expect(AppUpdateService.isNewerVersion('2.0.0', '1.9.9'), isTrue);
    });

    test('returns false for equal or older versions', () {
      expect(AppUpdateService.isNewerVersion('v1.1.1', '1.1.1'), isFalse);
      expect(AppUpdateService.isNewerVersion('1.1.0', '1.1.1'), isFalse);
      expect(AppUpdateService.isNewerVersion('1.0.9', '1.1.1'), isFalse);
    });

    test('handles prerelease and build suffixes cleanly', () {
      expect(AppUpdateService.parseSemver('v1.2.3+4'), [1, 2, 3]);
      expect(AppUpdateService.parseSemver('V2.0.1-beta.1'), [2, 0, 1]);
      expect(AppUpdateService.isNewerVersion('v1.2.0+5', '1.1.1'), isTrue);
    });
  });
}
