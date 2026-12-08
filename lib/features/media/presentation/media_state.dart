import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/config/welcome_media_item.dart';
import '../data/media_uri.dart';

/// Snapshot media sambutan untuk layar idle.
class MediaState {
  const MediaState({
    this.items = const <WelcomeMediaItem>[],
    this.index = 0,
    this.playing = false,
    this.failed = false,
  });

  final List<WelcomeMediaItem> items;
  final int index;
  final bool playing;
  final bool failed;

  int get count => items.length;

  WelcomeMediaItem? get current =>
      items.isEmpty ? null : items[index % items.length];

  String get title => current?.title ?? 'Welcome to AREA31';

  String get subtitle => current?.subtitle ?? 'Scan your pass to get started';

  MediaKind get kind => current?.kind ?? MediaKind.video;

  bool get isImage => kind == MediaKind.image;

  ImageProvider? get image {
    final item = current;
    if (item == null || item.kind != MediaKind.image) {
      return null;
    }
    return MediaUris.poster(item.source);
  }

  ImageProvider? get poster => MediaUris.poster(current?.poster);

  MediaState copyWith({
    List<WelcomeMediaItem>? items,
    int? index,
    bool? playing,
    bool? failed,
  }) {
    return MediaState(
      items: items ?? this.items,
      index: index ?? this.index,
      playing: playing ?? this.playing,
      failed: failed ?? this.failed,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MediaState &&
        listEquals(other.items, items) &&
        other.index == index &&
        other.playing == playing &&
        other.failed == failed;
  }

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(items), index, playing, failed);
}
