/// Jenis media pada carousel sambutan.
enum MediaKind { image, video }

/// Satu slide media sambutan.
class WelcomeMediaItem {
  const WelcomeMediaItem({
    required this.source,
    this.poster,
    this.title,
    this.subtitle,
    this.duration = const Duration(milliseconds: 12000),
    this.kind = MediaKind.video,
  });

  final String source;
  final String? poster;
  final String? title;
  final String? subtitle;
  final Duration duration;
  final MediaKind kind;

  WelcomeMediaItem copyWith({
    String? source,
    String? poster,
    String? title,
    String? subtitle,
    Duration? duration,
    MediaKind? kind,
  }) {
    return WelcomeMediaItem(
      source: source ?? this.source,
      poster: poster ?? this.poster,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      duration: duration ?? this.duration,
      kind: kind ?? this.kind,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is WelcomeMediaItem &&
        other.source == source &&
        other.poster == poster &&
        other.title == title &&
        other.subtitle == subtitle &&
        other.duration == duration &&
        other.kind == kind;
  }

  @override
  int get hashCode {
    return Object.hash(source, poster, title, subtitle, duration, kind);
  }
}
