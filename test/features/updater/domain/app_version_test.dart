import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/updater/domain/app_version.dart';
import 'package:rebuild_flutter/features/updater/domain/update_status.dart';

void main() {
  test('parse menerima polos, prefix v, dan build', () {
    expect(AppVersion.parse('2.5.1'), const AppVersion(2, 5, 1));
    expect(AppVersion.parse('v2.5.1'), const AppVersion(2, 5, 1));
    expect(AppVersion.parse('2.5.1+10'), const AppVersion(2, 5, 1, 10));
    expect(AppVersion.parse('  v1.0.0+2  '), const AppVersion(1, 0, 0, 2));
  });

  test('parse menolak format salah', () {
    expect(() => AppVersion.parse('2.5'), throwsFormatException);
    expect(() => AppVersion.parse('terbaru'), throwsFormatException);
    expect(() => AppVersion.parse(''), throwsFormatException);
  });

  test('perbandingan mayor, minor, patch, lalu build', () {
    expect(AppVersion.parse('2.5.1'), greaterThan(AppVersion.parse('2.5.0')));
    expect(AppVersion.parse('2.5.1+11'), greaterThan(AppVersion.parse('2.5.1+10')));
    expect(AppVersion.parse('2.5.1+10'), AppVersion.parse('2.5.1+10'));
    expect(AppVersion.parse('1.9.9'), lessThan(AppVersion.parse('2.0.0')));
    expect(AppVersion.parse('10.0.0') > AppVersion.parse('9.9.9'), isTrue);
  });

  test('status awal idle dan boleh cek', () {
    const state = UpdateState();
    expect(state.phase, UpdatePhase.idle);
    expect(state.canCheck, isTrue);
    expect(state.canInstall, isFalse);
  });

  test('available boleh install, downloading tidak', () {
    const available = UpdateState(phase: UpdatePhase.available);
    expect(available.canInstall, isTrue);
    expect(available.canCheck, isFalse);
    const downloading = UpdateState(phase: UpdatePhase.downloading);
    expect(downloading.canCheck, isFalse);
    expect(downloading.canInstall, isFalse);
  });
}
