import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/network/kiosk_http_client.dart';

void main() {
  test('root SSL.com tertanam sebagai sertifikat PEM valid', () {
    expect(kioskSslComRootPem, contains('-----BEGIN CERTIFICATE-----'));
    expect(kioskSslComRootPem, contains('-----END CERTIFICATE-----'));
  });

  test('client default memverifikasi sertifikat (tanpa bypass)', () {
    expect(kioskBadCertificateCallback(false), isNull);
    final client = createKioskHttpClient();
    client.close(force: true);
  });

  test('skipTlsVerify memasang callback yang menerima sertifikat apa pun', () {
    final callback = kioskBadCertificateCallback(true);
    expect(callback, isNotNull);
    final client = createKioskHttpClient(skipTlsVerify: true);
    client.close(force: true);
  });
}
