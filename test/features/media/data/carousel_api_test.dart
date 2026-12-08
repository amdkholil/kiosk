import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/features/media/data/carousel_api.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/http_transport.dart';

AppConfig configFor(String baseUrl) {
  return AppConfig.fromJson(<String, dynamic>{
    'version': 1,
    'crm_base_url': baseUrl,
    'username': 'device',
    'password': 'secret',
    'request_timeout_ms': 2000,
  });
}

class FakeTransport implements HttpTransport {
  FakeTransport(this.onGet);

  final Future<HttpResponseData> Function(Uri uri, String? basicAuth) onGet;
  Uri? lastUri;
  String? lastAuth;

  @override
  Future<HttpResponseData> get(
    Uri url, {
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) {
    lastUri = url;
    lastAuth = basicAuth;
    return onGet(url, basicAuth);
  }

  @override
  Future<HttpResponseData> put(
    Uri url, {
    required String body,
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) {
    throw UnimplementedError();
  }
}

void main() {
  test('parse relative media_url dan memakai Basic Auth', () async {
    final transport = FakeTransport(
      (uri, auth) async => const HttpResponseData(
        statusCode: 200,
        body:
            '{"count":1,"results":[{"id":1,"title":"Welcome",'
            '"subtitle":"AREA31","media_type":"image",'
            '"media_url":"/media/carousel/a.png",'
            '"updated_at":"2026-12-08T10:30:00"}]}',
      ),
    );
    final api = CarouselApi(
      config: configFor('https://crm.example.com/'),
      transport: transport,
    );

    final items = await api.fetch();

    expect(items, hasLength(1));
    expect(items.single.mediaUrl.toString(), contains('/media/carousel/a.png'));
    expect(items.single.kind.name, 'image');
    expect(transport.lastAuth, 'device:secret');
    expect(transport.lastUri?.path, '/api/kiosk/carousel');
  });

  test('media_url absolut dipertahankan', () async {
    final transport = FakeTransport(
      (uri, auth) async => const HttpResponseData(
        statusCode: 200,
        body:
            '{"results":[{"id":2,"media_type":"video",'
            '"media_url":"https://cdn.example.com/b.mp4",'
            '"updated_at":"2026-12-08T10:30:00"}]}',
      ),
    );
    final api = CarouselApi(
      config: configFor('https://crm.example.com/'),
      transport: transport,
    );

    final items = await api.fetch();

    expect(items.single.mediaUrl.toString(), 'https://cdn.example.com/b.mp4');
  });

  test('respons non-200 dan JSON invalid menjadi CarouselException', () async {
    final api = CarouselApi(
      config: configFor('https://crm.example.com/'),
      transport: FakeTransport(
        (uri, auth) async =>
            const HttpResponseData(statusCode: 500, body: '{}'),
      ),
    );
    await expectLater(api.fetch(), throwsA(isA<CarouselException>()));

    final invalid = CarouselApi(
      config: configFor('https://crm.example.com/'),
      transport: FakeTransport(
        (uri, auth) async =>
            const HttpResponseData(statusCode: 200, body: '<html>bad</html>'),
      ),
    );
    await expectLater(invalid.fetch(), throwsA(isA<CarouselException>()));
  });
}
