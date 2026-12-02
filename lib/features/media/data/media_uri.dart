import 'dart:io';

import 'package:flutter/material.dart';

/// Normalisasi sumber media dari konfigurasi ke URI yang dipahami player.
class MediaUris {
  const MediaUris._();

  static final RegExp _windowsAbsolute = RegExp(r'^[A-Za-z]:[\\/]');

  static String resolve(String source) {
    final lower = source.toLowerCase();
    if (lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('file://')) {
      return source;
    }
    if (source.startsWith('assets/')) {
      return 'asset:///$source';
    }
    if (_windowsAbsolute.hasMatch(source)) {
      return 'file:///${source.replaceAll('\\', '/')}';
    }
    if (source.startsWith('/')) {
      return 'file://$source';
    }
    throw ArgumentError.value(source, 'source', 'Sumber media tidak didukung');
  }

  /// Poster untuk [Image]; null jika sumber tidak dikenali.
  static ImageProvider? poster(String? source) {
    if (source == null) {
      return null;
    }
    final lower = source.toLowerCase();
    if (source.startsWith('assets/')) {
      return AssetImage(source);
    }
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return NetworkImage(source);
    }
    if (lower.startsWith('file://')) {
      return FileImage(File(Uri.parse(source).toFilePath()));
    }
    if (_windowsAbsolute.hasMatch(source) || source.startsWith('/')) {
      return FileImage(File(source));
    }
    return null;
  }
}
