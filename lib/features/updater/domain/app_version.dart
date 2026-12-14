/// Versi aplikasi `mayor.minor.patch+build` untuk perbandingan update.
///
/// Menerima prefix `v`, build opsional (`2.5.1`, `v2.5.1`, `2.5.1+10`).
/// Build ikut dibandingkan agar build baru dengan nama sama terdeteksi.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch, [this.build = 0]);

  final int major;
  final int minor;
  final int patch;
  final int build;

  static final RegExp _pattern = RegExp(
    r'^v?(\d+)\.(\d+)\.(\d+)(?:\+(\d+))?$',
  );

  factory AppVersion.parse(String raw) {
    final match = _pattern.firstMatch(raw.trim());
    if (match == null) {
      throw FormatException('Versi tidak valid: $raw');
    }
    return AppVersion(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      match.group(4) == null ? 0 : int.parse(match.group(4)!),
    );
  }

  static AppVersion? tryParse(String raw) {
    try {
      return AppVersion.parse(raw);
    } on FormatException {
      return null;
    }
  }

  @override
  int compareTo(AppVersion other) {
    for (final pair in <List<int>>[
      [major, other.major],
      [minor, other.minor],
      [patch, other.patch],
      [build, other.build],
    ]) {
      if (pair[0] != pair[1]) {
        return pair[0].compareTo(pair[1]);
      }
    }
    return 0;
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;

  bool operator <(AppVersion other) => compareTo(other) < 0;

  @override
  bool operator ==(Object other) {
    return other is AppVersion &&
        other.major == major &&
        other.minor == minor &&
        other.patch == patch &&
        other.build == build;
  }

  @override
  int get hashCode => Object.hash(major, minor, patch, build);

  @override
  String toString() => '$major.$minor.$patch+$build';
}
