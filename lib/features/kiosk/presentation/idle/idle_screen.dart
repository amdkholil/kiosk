import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/ui/canvas/kiosk_canvas.dart';
import '../../../../core/ui/theme/kiosk_theme.dart';
import '../../../../core/ui/widgets/kiosk_logo.dart';
import '../../../../core/ui/widgets/secret_tap_detector.dart';
import '../../../../core/ui/theme/design_tokens.dart';
import '../../../media/presentation/kiosk_video.dart';

/// Layar idle kiosk: header logo, kartu video, ajakan scan QR, langkah alur,
/// dan petunjuk lokasi scanner fisik.
class IdleScreen extends StatelessWidget {
  const IdleScreen({
    super.key,
    this.onClose,
    this.video,
    this.manualInput,
    this.mediaCount = 1,
    this.activeSlide = 0,
    this.mediaTitle = 'Welcome to AREA31',
    this.mediaSubtitle = 'Scan your pass to get started',
    this.now,
    this.embedded = false,
    this.onOpenConfig,
    this.onSwipeLeft,
    this.onSwipeRight,
    this.onToggleTheme,
  });

  final VoidCallback? onClose;
  final Widget? video;
  final Widget? manualInput;
  final int mediaCount;
  final int activeSlide;
  final String mediaTitle;
  final String mediaSubtitle;
  final DateTime? now;
  final bool embedded;
  final VoidCallback? onOpenConfig;
  final VoidCallback? onSwipeLeft;
  final VoidCallback? onSwipeRight;

  /// null = tombol tema nonaktif (ditampilkan tapi tidak bisa diketuk).
  final VoidCallback? onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final content = Stack(
      children: <Widget>[
        Positioned(
          left: KioskSpacing.page,
          top: 18,
          width: 344,
          height: 90,
          child: const Align(
            alignment: Alignment.centerLeft,
            child: KioskLogo(key: Key('home-logo')),
          ),
        ),
        Positioned(
          left: 220,
          top: 16,
          width: 508,
          height: 80,
          // Satu detector untuk seluruh blok jam. Tap di saklar tidak ikut
          // dihitung: InkWell saklar menang arena gesture atas detector.
          child: SecretTapDetector(
            onUnlock: onOpenConfig ?? () {},
            child: Align(
              alignment: Alignment.centerRight,
              child: _Clock(now: now, onToggleTheme: onToggleTheme),
            ),
          ),
        ),
        Positioned(
          left: KioskSpacing.page,
          top: 126,
          width: 688,
          height: 1,
          child: ColoredBox(color: KioskTheme.of(context).borderSoft),
        ),
        Positioned(
          left: KioskSpacing.page,
          top: 152,
          width: 688,
          height: 432,
          child: _HeroCard(
            video: video,
            title: mediaTitle,
            subtitle: mediaSubtitle,
            count: mediaCount,
            active: activeSlide,
            onSwipeLeft: onSwipeLeft,
            onSwipeRight: onSwipeRight,
          ),
        ),
        const Positioned(
          left: KioskSpacing.page,
          top: 680,
          width: 688,
          height: 120,
          child: _Steps(),
        ),
        const Positioned(
          left: 184,
          top: 850,
          width: 400,
          height: 260,
          child: _ScanCard(),
        ),
        if (manualInput != null)
          Positioned(
            left: 100,
            top: 1300,
            width: 568,
            height: 56,
            child: manualInput!,
          )
        else
          const Positioned(
            left: 184,
            top: 1160,
            width: 400,
            height: 40,
            child: _ScannerPill(),
          ),
        if (manualInput == null) ...<Widget>[
          Positioned(
            left: KioskSpacing.page,
            top: 1290,
            width: 688,
            height: 1,
            child: ColoredBox(color: KioskTheme.of(context).borderSoft),
          ),
          Positioned(
            left: KioskSpacing.page,
            top: 1306,
            width: 470,
            height: 18,
            child: Text(
              'Need help? Contact the security officer',
              style: KioskText.style(size: 12, color: KioskTheme.of(context).textMuted),
            ),
          ),
          Positioned(
            left: 520,
            top: 1306,
            width: 208,
            height: 18,
            child: const _AppVersionLabel(),
          ),
        ],
      ],
    );
    if (embedded) {
      return ColoredBox(color: KioskTheme.of(context).background, child: content);
    }
    return Scaffold(
      backgroundColor: KioskTheme.of(context).background,
      body: KioskCanvas(onClose: onClose, child: content),
    );
  }
}

class _AppVersionLabel extends StatefulWidget {
  const _AppVersionLabel();

  @override
  State<_AppVersionLabel> createState() => _AppVersionLabelState();
}

class _AppVersionLabelState extends State<_AppVersionLabel> {
  String _text = 'AREA31';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final build = info.buildNumber.isEmpty ? '' : '+${info.buildNumber}';
      final version = info.version.isEmpty ? '' : '  ·  v${info.version}$build';
      if (!mounted) {
        return;
      }
      setState(() {
        _text = 'AREA31$version';
      });
    } catch (_) {
      // Tetap tampilkan nama aplikasi bila metadata versi tidak tersedia.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _text,
      textAlign: TextAlign.right,
      style: KioskText.style(size: 11, color: KioskTheme.of(context).textMuted),
    );
  }
}

class _Clock extends StatefulWidget {
  const _Clock({this.now, this.onToggleTheme});

  final DateTime? now;
  final VoidCallback? onToggleTheme;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  Timer? _timer;
  late DateTime _now;

  static const List<String> _days = <String>[
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
    'SUN',
  ];
  static const List<String> _months = <String>[
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  @override
  void initState() {
    super.initState();
    _now = widget.now ?? DateTime.now();
    if (widget.now == null) {
      _timer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) {
          setState(() => _now = DateTime.now());
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _time {
    final hour = _now.hour.toString().padLeft(2, '0');
    final minute = _now.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String get _date {
    final day = _days[_now.weekday - 1];
    final month = _months[_now.month - 1];
    return '$day, ${_now.day} $month ${_now.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            _ThemeSwitch(onToggleTheme: widget.onToggleTheme),
            const SizedBox(width: 8),
            Text(
              _time,
              key: const Key('home-clock'),
              style: KioskText.style(
                size: 22,
                color: KioskTheme.of(context).text,
                weight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          'ONLINE  ·  $_date',
          style: KioskText.style(
            size: 10.5,
            color: KioskTheme.of(context).success,
          ).copyWith(letterSpacing: 1.6),
        ),
      ],
    );
  }
}

class _HeroCard extends StatefulWidget {
  const _HeroCard({
    required this.video,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.active,
    this.onSwipeLeft,
    this.onSwipeRight,
  });

  final Widget? video;
  final String title;
  final String subtitle;
  final int count;
  final int active;
  final VoidCallback? onSwipeLeft;
  final VoidCallback? onSwipeRight;

  @override
  State<_HeroCard> createState() => _HeroCardState();
}

class _HeroCardState extends State<_HeroCard> {
  static const double _minimumSwipe = 80;
  Offset? _start;
  double _dx = 0;
  double _dy = 0;

  void _onPanStart(DragStartDetails details) {
    _start = details.globalPosition;
    _dx = 0;
    _dy = 0;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final start = _start;
    if (start == null) {
      return;
    }
    _dx = details.globalPosition.dx - start.dx;
    _dy = details.globalPosition.dy - start.dy;
  }

  void _onPanEnd(DragEndDetails details) {
    final start = _start;
    _start = null;
    if (start == null || widget.count <= 1) {
      return;
    }
    if (_dx.abs() < _minimumSwipe || _dx.abs() <= _dy.abs() * 1.2) {
      return;
    }
    if (_dx < 0) {
      widget.onSwipeLeft?.call();
    } else {
      widget.onSwipeRight?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      key: const Key('home-video'),
      borderRadius: BorderRadius.circular(KioskRadii.media + 4),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: _onPanStart,
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            widget.video ?? const KioskVideoPoster(),
            DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  // Scrim foto selalu gelap di kedua tema agar teks putih terbaca.
                  colors: <Color>[Color(0x000E0C09), Color(0xE60E0C09)],
                  stops: <double>[0.45, 1],
                ),
              ),
            ),
            Positioned(
              left: 24,
              bottom: 78,
              width: 460,
              child: Text(
                widget.title,
                style: KioskText.style(
                  size: 26,
                  color: KioskPalette.text,
                  weight: FontWeight.bold,
                ),
              ),
            ),
            Positioned(
              left: 24,
              bottom: 50,
              width: 460,
              child: Text(
                widget.subtitle,
                style: KioskText.style(
                  size: 14,
                  color: KioskPalette.textSecondary,
                ),
              ),
            ),
            if (widget.count > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: 24,
                child: Row(
                  key: const Key('home-slide-dots'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(widget.count, (index) {
                    final selected = index == widget.active % widget.count;
                    return Container(
                      key: Key('home-slide-dot-$index'),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? KioskPalette.amber
                            : const Color(0xFF6B5B45),
                      ),
                    );
                  }),
                ),
              ),
            if (widget.count > 1)
              Positioned(
                right: 24,
                bottom: 20,
                child: Text(
                  '${(widget.active % widget.count) + 1} / ${widget.count}',
                  style: KioskText.style(
                    size: 11,
                    color: KioskPalette.textSecondary,
                  ).copyWith(letterSpacing: 1.2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScanCard extends StatelessWidget {
  const _ScanCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: KioskTheme.of(context).surface,
        borderRadius: BorderRadius.circular(KioskRadii.card),
        border: Border.all(color: KioskTheme.of(context).border, width: 1.5),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 24,
            right: 24,
            top: 26,
            child: Text(
              'SCAN TO CONTINUE',
              textAlign: TextAlign.center,
              style: KioskText.style(
                size: 11,
                color: KioskTheme.of(context).amber,
                weight: FontWeight.bold,
              ).copyWith(letterSpacing: 3),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 48,
            child: Text(
              'Scan your QR code',
              key: const Key('home-prompt'),
              textAlign: TextAlign.center,
              style: KioskText.style(
                size: 24,
                color: KioskTheme.of(context).text,
                weight: FontWeight.bold,
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 86,
            child: Text(
              'Your visitor pass opens the gate in seconds.',
              textAlign: TextAlign.center,
              style: KioskText.style(
                size: 15,
                color: KioskTheme.of(context).textSecondary,
              ),
            ),
          ),
          const Positioned(left: 0, top: 134, right: 0, child: _ScanChevrons()),
          Positioned(
            left: 24,
            right: 24,
            top: 184,
            child: Text(
              'Hold your pass 15–20 cm from the scanner',
              textAlign: TextAlign.center,
              style: KioskText.style(
                size: 14,
                color: KioskTheme.of(context).textSecondary,
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 210,
            child: Text(
              'Trouble scanning? Ask a staff member for help.',
              textAlign: TextAlign.center,
              style: KioskText.style(size: 12, color: KioskTheme.of(context).textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanChevrons extends StatefulWidget {
  const _ScanChevrons();

  @override
  State<_ScanChevrons> createState() => _ScanChevronsState();
}

class _ScanChevronsState extends State<_ScanChevrons>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _opacity(int index) {
    final phase = (_controller.value + index * 0.18) % 1.0;
    return phase < 0.6 ? 0.25 + phase : 1.0 - (phase - 0.6) * 1.8;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: List<Widget>.generate(3, (index) {
            return Opacity(
              opacity: _opacity(index).clamp(0.15, 1.0),
              child: SizedBox(
                width: 36,
                height: 14,
                child: CustomPaint(
                  painter: _ChevronPainter(
                    color: KioskTheme.of(context).amber,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const Key('home-steps'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: _Step(
            number: '1',
            title: 'Scan pass',
            subtitle: 'QR or manual code',
            active: true,
          ),
        ),
        const _StepConnector(),
        Expanded(
          child: _Step(
            number: '2',
            title: 'Verify face',
            subtitle: 'Camera check',
            active: false,
          ),
        ),
        const _StepConnector(),
        Expanded(
          child: _Step(
            number: '3',
            title: 'Check in / out',
            subtitle: 'Gate opens',
            active: false,
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.active,
  });

  final String number;
  final String title;
  final String subtitle;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? KioskTheme.of(context).amber : KioskTheme.of(context).elevated,
            shape: BoxShape.circle,
            border: active
                ? null
                : Border.all(color: KioskTheme.of(context).border, width: 1.5),
          ),
          child: Text(
            number,
            style: KioskText.style(
              size: 15,
              color: active ? KioskTheme.of(context).ink : KioskTheme.of(context).textMuted,
              weight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: KioskText.style(
                  size: 15,
                  color: active ? KioskTheme.of(context).text : KioskTheme.of(context).textSecondary,
                  weight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: KioskText.style(size: 12, color: KioskTheme.of(context).textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepConnector extends StatelessWidget {
  const _StepConnector();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 1.5,
      margin: const EdgeInsets.only(top: 20, left: 4, right: 4),
      color: KioskTheme.of(context).border,
    );
  }
}

class _ScannerPill extends StatelessWidget {
  const _ScannerPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('home-scanner-hint'),
      decoration: BoxDecoration(
        color: KioskTheme.of(context).chipAmberSurface,
        borderRadius: BorderRadius.circular(KioskRadii.pill),
        border: Border.all(color: KioskTheme.of(context).chipAmberBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 16,
            height: 18,
            child: CustomPaint(
                  painter: _DownArrowPainter(
                    color: KioskTheme.of(context).amber,
                  ),
                ),
          ),
          const SizedBox(width: 10),
          Text(
            'QR SCANNER IS BELOW THE SCREEN',
            style: KioskText.style(
              size: 11,
              color: KioskTheme.of(context).amber,
              weight: FontWeight.bold,
            ).copyWith(letterSpacing: 1.2),
          ),
        ],
      ),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  const _ChevronPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ChevronPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _DownArrowPainter extends CustomPainter {
  const _DownArrowPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width / 2, size.height)
      ..moveTo(0, size.height - 7)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, size.height - 7);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _DownArrowPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Saklar tema manual di kiri jam: matahari di mode gelap (ke terang),
/// bulan di mode terang (ke gelap).
///
/// Lingkaran visual dibuat sekecil font jam (±28px) tetapi area sentuh
/// tetap 56x56 mengikuti kotak hit-nya.
class _ThemeSwitch extends StatelessWidget {
  const _ThemeSwitch({this.onToggleTheme});

  final VoidCallback? onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final theme = KioskTheme.of(context);
    final isLight = KioskTheme.modeOf(context) == KioskBrightness.light;
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        key: const Key('theme-switch'),
        customBorder: const CircleBorder(),
        onTap: onToggleTheme,
        child: SizedBox(
          width: 56,
          height: 56,
          child: Center(
            child: CustomPaint(
              size: const Size(24, 24),
              painter: _ThemeGlyphPainter(
                light: isLight,
                ring: theme.border,
                fill: theme.surface,
                primary: theme.amber,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ikon matahari/bulan yang digambar manual agar tidak bergantung font ikon
/// (konsisten dengan painter lain di layar ini; stabil di golden test).
class _ThemeGlyphPainter extends CustomPainter {
  const _ThemeGlyphPainter({
    required this.light,
    required this.ring,
    required this.fill,
    required this.primary,
  });

  final bool light;
  final Color ring;
  final Color fill;
  final Color primary;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    canvas.drawCircle(center, radius - 1, Paint()..color = fill);
    canvas.drawCircle(
      center,
      radius - 1,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    if (light) {
      // Bulan sabit: piringan penuh lalu potong dengan warna permukaan.
      final moon = center + Offset(-radius * 0.05, -radius * 0.05);
      canvas.drawCircle(moon, radius * 0.42, Paint()..color = primary);
      canvas.drawCircle(
        moon + Offset(radius * 0.28, -radius * 0.28),
        radius * 0.36,
        Paint()..color = fill,
      );
      return;
    }
    // Matahari: inti + 8 sinar.
    canvas.drawCircle(center, radius * 0.3, Paint()..color = primary);
    const rays = 8;
    final line = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < rays; i++) {
      final angle = (i / rays) * math.pi * 2;
      final dir = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + dir * radius * 0.45,
        center + dir * radius * 0.68,
        line,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ThemeGlyphPainter oldDelegate) =>
      oldDelegate.light != light ||
      oldDelegate.ring != ring ||
      oldDelegate.fill != fill ||
      oldDelegate.primary != primary;
}
