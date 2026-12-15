import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('aset logo header tersedia', () async {
    final data = await rootBundle.load('assets/logo_header.png');
    expect(data.lengthInBytes, greaterThan(0));
  });

  test('aset logo header terang tersedia', () async {
    final data = await rootBundle.load('assets/logo_header_light.png');
    expect(data.lengthInBytes, greaterThan(0));
  });

  test('poster video tersedia sebagai fallback media', () async {
    final data = await rootBundle.load('assets/images/intro_poster.jpg');
    expect(data.lengthInBytes, greaterThan(0));
  });
}
