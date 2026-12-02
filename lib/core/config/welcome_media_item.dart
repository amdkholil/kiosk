/// Satu slide media sambutan dari konfigurasi.
class WelcomeMediaItem {
  const WelcomeMediaItem({
    required this.source,
    this.poster,
    this.title,
    this.subtitle,
    this.duration = const Duration(milliseconds: 12000),
  });

  final String source;
  final String? poster;
  final String? title;
  final String? subtitle;
  final Duration duration;
}
