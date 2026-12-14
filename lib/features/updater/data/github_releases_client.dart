import 'dart:convert';

import '../../../features/kiosk/data/crm/http_transport.dart';
import '../domain/app_version.dart';
import '../domain/update_status.dart';

/// Kegagalan alur update yang pesannya aman ditampilkan ke operator.
class UpdateException implements Exception {
  UpdateException(this.message);

  final String message;

  @override
  String toString() => 'UpdateException: $message';
}

/// Membaca rilis terbaru dari GitHub Releases API publik.
class GithubReleasesClient {
  GithubReleasesClient({
    required this.transport,
    required this.repo,
    this.timeout = const Duration(seconds: 15),
  });

  final HttpTransport transport;

  /// `owner/name`, mis. `amdkholil/kiosk`.
  final String repo;
  final Duration timeout;

  static const Map<String, String> _headers = <String, String>{
    'Accept': 'application/vnd.github+json',
  };

  Future<UpdateRelease> latest() async {
    final uri = Uri.https('api.github.com', '/repos/$repo/releases/latest');
    final HttpResponseData response;
    try {
      response = await transport.get(
        uri,
        timeout: timeout,
        headers: _headers,
      );
    } on TransportException catch (error) {
      throw UpdateException('Gagal memeriksa update: ${error.message}');
    }
    if (response.statusCode == 404) {
      throw UpdateException('Belum ada rilis yang dipublish.');
    }
    if (response.statusCode == 403) {
      throw UpdateException(
        'Batas akses GitHub tercapai, coba lagi nanti.',
      );
    }
    if (response.statusCode != 200) {
      throw UpdateException(
        'Gagal memeriksa update (HTTP ${response.statusCode}).',
      );
    }
    return _parse(response.body);
  }

  UpdateRelease _parse(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw UpdateException('Respons rilis tidak valid.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw UpdateException('Respons rilis tidak valid.');
    }
    final tag = (decoded['tag_name'] ?? '').toString().trim();
    if (tag.isEmpty) {
      throw UpdateException('Rilis tanpa tag versi.');
    }
    final version = AppVersion.tryParse(tag);
    if (version == null) {
      throw UpdateException('Tag versi tidak dikenali: $tag.');
    }
    final assets = decoded['assets'];
    if (assets is! List) {
      throw UpdateException('Rilis tanpa daftar artifact.');
    }
    String? installerName;
    Uri? installerUrl;
    var installerSize = 0;
    for (final entry in assets) {
      if (entry is! Map) {
        continue;
      }
      final name = (entry['name'] ?? '').toString();
      if (!name.endsWith('.exe')) {
        continue;
      }
      final url = (entry['browser_download_url'] ?? '').toString();
      if (url.isEmpty) {
        continue;
      }
      installerName = name;
      installerUrl = Uri.tryParse(url);
      installerSize = (entry['size'] as num?)?.toInt() ?? 0;
      break;
    }
    if (installerName == null || installerUrl == null) {
      throw UpdateException('Artifact installer tidak ditemukan di rilis.');
    }
    Uri? checksumUrl;
    for (final entry in assets) {
      if (entry is! Map) {
        continue;
      }
      if ((entry['name'] ?? '').toString() != '$installerName.sha256') {
        continue;
      }
      final url = (entry['browser_download_url'] ?? '').toString();
      checksumUrl = Uri.tryParse(url);
      break;
    }
    if (checksumUrl == null) {
      throw UpdateException('Checksum rilis belum dipublish.');
    }
    return UpdateRelease(
      version: version,
      notes: (decoded['body'] ?? '').toString(),
      installerUrl: installerUrl,
      installerSize: installerSize,
      checksumUrl: checksumUrl,
    );
  }
}
