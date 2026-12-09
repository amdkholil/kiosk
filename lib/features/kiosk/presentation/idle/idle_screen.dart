import 'dart:async';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/ui/canvas/kiosk_canvas.dart';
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

  @override
  Widget build(BuildContext context) {
    final content = Stack(
      children: <Widget>[
        const Positioned(
          left: KioskSpacing.page,
          top: 18,
          width: 344,
          height: 90,
          child: _HeaderLogo(),
        ),
        Positioned(
          left: 220,
          top: 30,
          width: 508,
          child: SecretTapDetector(
            onUnlock: onOpenConfig ?? () {},
            child: _Clock(now: now),
          ),
        ),
        Positioned(
          left: KioskSpacing.page,
          top: 126,
          width: 688,
          height: 1,
          child: ColoredBox(color: KioskColors.borderSoft),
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
            child: ColoredBox(color: KioskColors.borderSoft),
          ),
          Positioned(
            left: KioskSpacing.page,
            top: 1306,
            width: 470,
            height: 18,
            child: Text(
              'Need help? Contact the security officer',
              style: KioskText.style(size: 12, color: KioskColors.textMuted),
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
      return ColoredBox(color: KioskColors.background, child: content);
    }
    return Scaffold(
      backgroundColor: KioskColors.background,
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
      style: KioskText.style(size: 11, color: KioskColors.textMuted),
    );
  }
}

class _HeaderLogo extends StatelessWidget {
  const _HeaderLogo();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Image.asset(
        'assets/logo_header.png',
        key: const Key('home-logo'),
        width: 294,
        height: 74,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Text(
          'AREA31',
          style: KioskText.style(
            size: 30,
            color: KioskColors.amber,
            weight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _Clock extends StatefulWidget {
  const _Clock({this.now});

  final DateTime? now;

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
      children: <Widget>[
        Text(
          _time,
          key: const Key('home-clock'),
          style: KioskText.style(
            size: 22,
            color: KioskColors.text,
            weight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'ONLINE  ·  $_date',
          style: KioskText.style(
            size: 10.5,
            color: KioskColors.success,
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
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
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
                  color: KioskColors.text,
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
                  color: KioskColors.textSecondary,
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
                            ? KioskColors.amber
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
                    color: KioskColors.textSecondary,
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
        color: KioskColors.surface,
        borderRadius: BorderRadius.circular(KioskRadii.card),
        border: Border.all(color: KioskColors.border, width: 1.5),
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
                color: KioskColors.amber,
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
                color: KioskColors.text,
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
                color: KioskColors.textSecondary,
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
                color: KioskColors.textSecondary,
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
              style: KioskText.style(size: 12, color: KioskColors.textMuted),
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
              child: const SizedBox(
                width: 36,
                height: 14,
                child: CustomPaint(painter: _ChevronPainter()),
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
            color: active ? KioskColors.amber : KioskColors.elevated,
            shape: BoxShape.circle,
            border: active
                ? null
                : Border.all(color: KioskColors.border, width: 1.5),
          ),
          child: Text(
            number,
            style: KioskText.style(
              size: 15,
              color: active ? KioskColors.ink : KioskColors.textMuted,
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
                  color: active ? KioskColors.text : KioskColors.textSecondary,
                  weight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: KioskText.style(size: 12, color: KioskColors.textMuted),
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
      color: KioskColors.border,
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
        color: const Color(0xFF2A1F10),
        borderRadius: BorderRadius.circular(KioskRadii.pill),
        border: Border.all(color: const Color(0xFF4A3A1E)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const SizedBox(
            width: 16,
            height: 18,
            child: CustomPaint(painter: _DownArrowPainter()),
          ),
          const SizedBox(width: 10),
          Text(
            'QR SCANNER IS BELOW THE SCREEN',
            style: KioskText.style(
              size: 11,
              color: KioskColors.amber,
              weight: FontWeight.bold,
            ).copyWith(letterSpacing: 1.2),
          ),
        ],
      ),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  const _ChevronPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = KioskColors.amber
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
  bool shouldRepaint(covariant _ChevronPainter oldDelegate) => false;
}

class _DownArrowPainter extends CustomPainter {
  const _DownArrowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = KioskColors.amber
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
  bool shouldRepaint(covariant _DownArrowPainter oldDelegate) => false;
}
