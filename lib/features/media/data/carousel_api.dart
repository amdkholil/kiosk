import 'dart:convert';

import '../../../core/config/app_config.dart';
import '../../../core/config/welcome_media_item.dart';
import '../../kiosk/data/crm/http_transport.dart';

class CarouselException implements Exception {
  CarouselException(this.message);

  final String message;

  @override
  String toString() => 'CarouselException: $message';
}

class CarouselItemData {
  const CarouselItemData({
    required this.id,
    required this.mediaUrl,
    required this.kind,
    required this.updatedAt,
    this.title,
    this.subtitle,
  });

  final int id;
  final Uri mediaUrl;
  final MediaKind kind;
  final String updatedAt;
  final String? title;
  final String? subtitle;
}

class CarouselApi {
  CarouselApi({required this.config, required this.transport});

  final AppConfig config;
  final HttpTransport transport;

  String? get _basicAuth {
    final username = config.username;
    final password = config.password;
    if (username == null || password == null) {
      return null;
    }
    return '$username:$password';
  }

  Future<List<CarouselItemData>> fetch() async {
    final uri = config.crmBaseUrl.resolve('api/kiosk/carousel');
    final HttpResponseData response;
    try {
      response = await transport.get(
        uri,
        timeout: config.requestTimeout,
        headers: const <String, String>{
          'Accept': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
        },
        basicAuth: _basicAuth,
      );
    } on TransportException catch (error) {
      throw CarouselException(error.message);
    }

    if (response.statusCode != 200) {
      throw CarouselException(
        'Carousel mengembalikan status ${response.statusCode}',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw CarouselException('Respons carousel bukan JSON valid');
    }
    if (decoded is! Map) {
      throw CarouselException('Respons carousel bukan objek JSON');
    }
    final map = decoded.map((key, value) => MapEntry(key.toString(), value));
    final results = map['results'];
    if (results is! List) {
      throw CarouselException('Respons carousel tidak memuat results');
    }

    final items = <CarouselItemData>[];
    for (final entry in results) {
      if (entry is! Map) {
        throw CarouselException('Item carousel bukan objek');
      }
      items.add(_parseItem(entry.map((k, v) => MapEntry(k.toString(), v))));
    }
    return items;
  }

  CarouselItemData _parseItem(Map<String, dynamic> map) {
    final id = map['id'];
    if (id is! int) {
      throw CarouselException('Item carousel tanpa id valid');
    }
    final mediaUrl = map['media_url'];
    if (mediaUrl is! String || mediaUrl.trim().isEmpty) {
      throw CarouselException('Item carousel tanpa media_url');
    }
    final mediaType = map['media_type'];
    if (mediaType is! String) {
      throw CarouselException('Item carousel tanpa media_type');
    }
    final kind = switch (mediaType) {
      'image' => MediaKind.image,
      'video' => MediaKind.video,
      _ => throw CarouselException('media_type tidak dikenal: $mediaType'),
    };
    final updatedAt = map['updated_at'];
    if (updatedAt is! String || updatedAt.trim().isEmpty) {
      throw CarouselException('Item carousel tanpa updated_at');
    }

    final parsed = Uri.parse(mediaUrl.trim());
    final resolved = parsed.hasScheme
        ? parsed
        : config.crmBaseUrl.resolveUri(parsed);

    return CarouselItemData(
      id: id,
      mediaUrl: resolved,
      kind: kind,
      updatedAt: updatedAt,
      title: _text(map['title']),
      subtitle: _text(map['subtitle']),
    );
  }

  String? _text(Object? value) {
    if (value is! String || value.trim().isEmpty) {
      return null;
    }
    return value.trim();
  }
}
