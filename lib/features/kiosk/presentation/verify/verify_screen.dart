import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/ui/canvas/kiosk_canvas.dart';
import '../../../../core/ui/theme/kiosk_theme.dart';
import '../../../../core/ui/theme/design_tokens.dart';
import '../../../../core/ui/widgets/kiosk_button.dart';
import '../../../../core/ui/widgets/kiosk_logo.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../face/domain/face_monitor.dart';
import '../../../face/domain/face_observation.dart';
import '../../../kiosk/domain/visitor.dart';

/// Layar verifikasi pengunjung: kamera, detail dari CRM, dan satu aksi utama.
class VerifyScreen extends StatelessWidget {
  const VerifyScreen({
    super.key,
    required this.visitor,
    required this.actionLabel,
    required this.onAction,
    this.cameraPreview,
    this.cameraReady = false,
    this.cameraError,
    this.onCameraRetry,
    this.onClose,
    this.hideAction = false,
    this.actionEnabled = true,
    this.onCancel,
    this.overlay,
    this.faceMonitor,
    this.faceMonitorPaused = false,
    this.showLandmarkLabels = false,
    this.showFaceBox = true,
    this.embedded = false,
  });

  final VisitorDetail visitor;
  final String actionLabel;
  final VoidCallback onAction;
  final Widget? cameraPreview;
  final bool cameraReady;
  final String? cameraError;
  final Future<void> Function()? onCameraRetry;
  final VoidCallback? onClose;
  final bool hideAction;

  /// Menonaktifkan aksi utama tanpa menyembunyikannya (mis. kamera belum siap).
  final bool actionEnabled;
  final VoidCallback? onCancel;
  final Widget? overlay;
  final FaceMonitor? faceMonitor;

  /// Jeda loop live saat capture berjalan (state dipertahankan).
  final bool faceMonitorPaused;

  /// Menggambar titik + label landmark (mata, hidung, mulut) di overlay.
  final bool showLandmarkLabels;

  /// Menggambar kotak wajah (+ landmark bila aktif). Badge status tetap live.
  final bool showFaceBox;
  final bool embedded;

  bool get _isCheckout => actionLabel == 'Check Out';

  @override
  Widget build(BuildContext context) {
    // Saat check-out tidak ada kamera: panel preview disembunyikan dan
    // blok bawah digeser ke atas sebesar tinggi panel + jaraknya (498).
    final dy = _isCheckout ? -498.0 : 0.0;
    final content = Stack(
      children: <Widget>[
        Positioned(
          left: KioskSpacing.page,
          top: 18,
          width: 344,
          height: 90,
          child: Align(
            alignment: Alignment.centerLeft,
            child: KioskLogo(key: const Key('verify-logo')),
          ),
        ),
        Positioned(
          left: 380,
          top: 32,
          width: 348,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                _isCheckout ? 'CHECK-OUT' : 'STEP 2 / 3',
                style: KioskText.style(
                  size: 13,
                  color: KioskTheme.of(context).amber,
                  weight: FontWeight.bold,
                ).copyWith(letterSpacing: 2.5),
              ),
              const SizedBox(height: 6),
              Text(
                _isCheckout ? 'SECURE SESSION' : 'FACE VERIFICATION  ·  SECURE SESSION',
                style: KioskText.style(
                  size: 10.5,
                  color: KioskTheme.of(context).textSecondary,
                ).copyWith(letterSpacing: 1.4),
              ),
            ],
          ),
        ),
        Positioned(
          left: KioskSpacing.page,
          top: 126,
          width: 688,
          height: 1,
          child: ColoredBox(color: KioskTheme.of(context).borderSoft),
        ),
        if (!_isCheckout)
          Positioned(
            left: KioskSpacing.page,
            top: 152,
            width: 688,
            height: 470,
            child: _CameraPanel(
              preview: cameraPreview,
              ready: cameraReady,
              errorMessage: cameraError,
              onRetry: onCameraRetry,
              faceMonitor: faceMonitor,
              faceMonitorPaused: faceMonitorPaused,
              showLandmarks: showLandmarkLabels,
              showFaceBox: showFaceBox,
            ),
          ),
        Positioned(
          left: KioskSpacing.page,
          top: 650 + dy,
          width: 688,
          height: 446,
          child: _VisitorCard(visitor: visitor),
        ),
        if (!hideAction)
          Positioned(
            left: KioskSpacing.page,
            top: 1128 + dy,
            width: 688,
            height: 88,
            child: KioskButton(
              key: const Key('primary-action'),
              label: actionLabel,
              onPressed: actionEnabled ? onAction : null,
              height: 88,
              labelSize: 22,
              variant: _isCheckout
                  ? KioskButtonVariant.outline
                  : KioskButtonVariant.primary,
              icon: SizedBox(
                width: 28,
                height: 26,
                child: CustomPaint(
                  painter: _ActionIconPainter(
                      checkout: _isCheckout,
                      color: _isCheckout
                          ? KioskTheme.of(context).amberBright
                          : KioskTheme.of(context).ink,
                    ),
                ),
              ),
            ),
          ),
        if (!hideAction && onCancel != null)
          Positioned(
            left: 264,
            top: 1240 + dy,
            width: 240,
            height: 56,
            child: KioskButton(
              key: const Key('cancel-action'),
              label: 'Cancel',
              onPressed: onCancel,
              variant: KioskButtonVariant.ghost,
              icon: SizedBox(
                width: 20,
                height: 20,
                child: CustomPaint(
                      painter: _CancelIconPainter(
                        color: KioskTheme.of(context).textSecondary,
                      ),
                    ),
              ),
            ),
          ),
        Positioned(
          left: KioskSpacing.page,
          top: 1316 + dy,
          width: 688,
          child: Text(
            _isCheckout
                ? 'No photo is taken for check-out.'
                : 'A photo is captured for security verification.',
            textAlign: TextAlign.center,
            style: KioskText.style(size: 12, color: KioskTheme.of(context).textMuted),
          ),
        ),
        if (overlay != null) Positioned.fill(child: overlay!),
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

class _CameraPanel extends StatelessWidget {
  const _CameraPanel({
    required this.preview,
    required this.ready,
    this.errorMessage,
    this.onRetry,
    this.faceMonitor,
    this.faceMonitorPaused = false,
    this.showLandmarks = false,
    this.showFaceBox = true,
  });

  final Widget? preview;
  final bool ready;
  final String? errorMessage;
  final Future<void> Function()? onRetry;
  final FaceMonitor? faceMonitor;
  final bool faceMonitorPaused;
  final bool showLandmarks;
  final bool showFaceBox;

  @override
  Widget build(BuildContext context) {
    final current = preview;
    return Container(
      key: const Key('verify-camera'),
      decoration: BoxDecoration(
        color: KioskTheme.of(context).viewfinderDeep,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: KioskTheme.of(context).border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (ready && current != null)
            FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(width: 707, height: 401, child: current),
            )
          else ...<Widget>[
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[KioskTheme.of(context).viewfinderMid, KioskTheme.of(context).viewfinderDeep],
                ),
              ),
            ),
            Align(
              alignment: const Alignment(0, -0.48),
              child: Container(
                width: 88,
                height: 112,
                decoration: BoxDecoration(
                  color: KioskTheme.of(context).border.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(60),
                ),
              ),
            ),
            Align(
              alignment: const Alignment(0, 0.12),
              child: Container(
                width: 24,
                height: 60,
                color: KioskTheme.of(context).border.withValues(alpha: 0.6),
              ),
            ),
            Align(
              alignment: const Alignment(0, 0.72),
              child: Container(
                width: 260,
                height: 250,
                decoration: BoxDecoration(
                  color: KioskTheme.of(context).border.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(160),
                ),
              ),
            ),
          ],
          Positioned.fill(
            child: CustomPaint(
              key: Key('verify-face-guide'),
              painter: _FaceOvalPainter(
                      color: KioskTheme.of(context).amber.withValues(alpha: 0.85),
                    ),
            ),
          ),
          if (faceMonitor != null)
            Positioned.fill(
              child: _LiveFaceBox(
                monitor: faceMonitor!,
                showLandmarks: showLandmarks,
                showFaceBox: showFaceBox,
              ),
            ),
          Positioned(
            left: 220,
            top: 180,
            width: 248,
            height: 2,
            child: ColoredBox(color: KioskTheme.of(context).amber.withValues(alpha: 0.28)),
          ),
          Positioned(
            left: 16,
            top: 16,
            width: 28,
            height: 28,
            child: CustomPaint(
              painter: _CornerPainter(
                top: true,
                left: true,
                color: KioskTheme.of(
                  context,
                ).amber.withValues(alpha: 0.8),
              ),
            ),
          ),
          Positioned(
            right: 16,
            top: 16,
            width: 28,
            height: 28,
            child: CustomPaint(
              painter: _CornerPainter(
                top: true,
                left: false,
                color: KioskTheme.of(
                  context,
                ).amber.withValues(alpha: 0.8),
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 16,
            width: 28,
            height: 28,
            child: CustomPaint(
              painter: _CornerPainter(top: false, left: false, color: KioskTheme.of(context).amber.withValues(alpha: 0.8)),
            ),
          ),
          Positioned(
            left: 16,
            bottom: 16,
            width: 28,
            height: 28,
            child: CustomPaint(
              painter: _CornerPainter(
                top: false,
                left: true,
                color: KioskTheme.of(
                  context,
                ).amber.withValues(alpha: 0.8),
              ),
            ),
          ),
          Positioned(
            left: 20,
            top: 20,
            child: _CameraBadge(
              // Di atas preview kamera: selalu palet terang di atas gelap.
              dot: const Color(0xFFF87171),
              text: 'LIVE · CAM 01',
              color: KioskPalette.text,
            ),
          ),
          Positioned(
            right: 20,
            top: 20,
            child: _LiveFaceBadge(
              monitor: faceMonitor,
              paused: faceMonitorPaused,
            ),
          ),
          Positioned(
            left: 164,
            bottom: 22,
            width: 360,
            height: 44,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0E0C09).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(KioskRadii.pill),
                border: Border.all(color: const Color(0xFF3A2E1E)),
              ),
              alignment: Alignment.center,
              child: Text(
                ready
                    ? 'Center your face in the oval'
                    : (errorMessage ?? 'Camera not ready'),
                key: const Key('verify-camera-status'),
                style: KioskText.style(
                  size: 14,
                  color: KioskPalette.textSecondary,
                ),
              ),
            ),
          ),
          if (!ready && onRetry != null)
            Positioned(
              left: 274,
              bottom: 72,
              width: 140,
              height: 40,
              child: _RetryButton(onRetry: onRetry!),
            ),
        ],
      ),
    );
  }
}

class _LiveFaceBadge extends StatefulWidget {
  const _LiveFaceBadge({this.monitor, this.paused = false});

  final FaceMonitor? monitor;
  final bool paused;

  @override
  State<_LiveFaceBadge> createState() => _LiveFaceBadgeState();
}

class _LiveFaceBadgeState extends State<_LiveFaceBadge> {
  @override
  void initState() {
    super.initState();
    if (!widget.paused) {
      widget.monitor?.start();
    }
  }

  @override
  void didUpdateWidget(covariant _LiveFaceBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.monitor != widget.monitor) {
      oldWidget.monitor?.stop();
      if (!widget.paused) {
        widget.monitor?.start();
      }
      return;
    }
    if (widget.monitor != null && oldWidget.paused != widget.paused) {
      if (widget.paused) {
        widget.monitor!.pause();
      } else {
        widget.monitor!.start();
      }
    }
  }

  @override
  void dispose() {
    widget.monitor?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final monitor = widget.monitor;
    if (monitor == null) {
      return const _CameraBadge(
        dot: KioskPalette.amber,
        text: 'FACE CHECK',
        color: KioskPalette.amber,
        bordered: true,
      );
    }
    return AnimatedBuilder(
      animation: monitor,
      builder: (context, _) {
        final status = monitor.state.status;
        final color = switch (status) {
          LiveFaceStatus.detected => const Color(0xFF34D399),
          LiveFaceStatus.noFace => const Color(0xFFF87171),
        };
        return _CameraBadge(
          dot: color,
          text: status.label,
          color: color,
          bordered: true,
        );
      },
    );
  }
}

class _LiveFaceBox extends StatelessWidget {
  const _LiveFaceBox({
    required this.monitor,
    this.showLandmarks = false,
    this.showFaceBox = true,
  });

  final FaceMonitor monitor;
  final bool showLandmarks;
  final bool showFaceBox;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: monitor,
      builder: (context, _) {
        if (!showFaceBox) {
          return const SizedBox.shrink();
        }
        final state = monitor.state;
        final box = state.box;
        if (box == null || state.status == LiveFaceStatus.noFace) {
          return const SizedBox.shrink();
        }
        final landmarks = <_LandmarkDot>[];
        if (showLandmarks) {
          if (state.leftEye != null) {
            landmarks.add(_LandmarkDot(state.leftEye!, 'Left eye'));
          }
          if (state.rightEye != null) {
            landmarks.add(_LandmarkDot(state.rightEye!, 'Right eye'));
          }
          if (state.nose != null) {
            landmarks.add(_LandmarkDot(state.nose!, 'Nose'));
          }
          if (state.mouth != null) {
            landmarks.add(_LandmarkDot(state.mouth!, 'Mouth'));
          }
        }
        return CustomPaint(
          key: const Key('live-face-box'),
          painter: _FaceBoxPainter(
            box: box,
            color: state.status == LiveFaceStatus.detected
                ? const Color(0xFF34D399)
                : KioskPalette.amber,
            landmarks: landmarks,
          ),
        );
      },
    );
  }
}

class _LandmarkDot {
  const _LandmarkDot(this.point, this.label);

  final NormalizedPoint point;
  final String label;
}

class _FaceBoxPainter extends CustomPainter {
  const _FaceBoxPainter({
    required this.box,
    required this.color,
    this.landmarks = const <_LandmarkDot>[],
  });

  final NormalizedBox box;
  final Color color;
  final List<_LandmarkDot> landmarks;

  @override
  void paint(Canvas canvas, Size size) {
    const previewWidth = 707.0;
    const previewHeight = 401.0;
    final scale = math.max(
      size.width / previewWidth,
      size.height / previewHeight,
    );
    final displayedWidth = previewWidth * scale;
    final displayedHeight = previewHeight * scale;
    final offsetX = (size.width - displayedWidth) / 2;
    final offsetY = (size.height - displayedHeight) / 2;
    Offset mapPoint(NormalizedPoint point) => Offset(
      offsetX + point.x * displayedWidth,
      offsetY + point.y * displayedHeight,
    );
    final rect = Rect.fromLTWH(
      offsetX + box.left * displayedWidth,
      offsetY + box.top * displayedHeight,
      box.width * displayedWidth,
      box.height * displayedHeight,
    ).intersect(Offset.zero & size);
    if (rect.isEmpty) {
      return;
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(10)),
      paint,
    );
    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    for (final dot in landmarks) {
      if (!dot.point.isNormalized) {
        continue;
      }
      final center = mapPoint(dot.point);
      if (!(Offset.zero & size).contains(center)) {
        continue;
      }
      canvas.drawCircle(center, 6, dotPaint);
      canvas.drawCircle(
        center,
        6,
        Paint()
          ..color = const Color(0xFF000000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final textPainter = TextPainter(
        text: TextSpan(
          text: dot.label,
          style: const TextStyle(
            fontFamily: 'LiberationSans',
            fontSize: 18,
            color: Color(0xFFFFFFFF),
            shadows: <Shadow>[
              Shadow(
                color: Color(0xFF000000),
                offset: Offset(1, 1),
                blurRadius: 3,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      var dx = center.dx + 12;
      var dy = center.dy - textPainter.height - 10;
      if (dx + textPainter.width > size.width) {
        dx = center.dx - textPainter.width - 12;
      }
      if (dy < 0) {
        dy = center.dy + 12;
      }
      textPainter.paint(canvas, Offset(dx, dy));
    }
  }

  @override
  bool shouldRepaint(covariant _FaceBoxPainter oldDelegate) {
    return oldDelegate.box.left != box.left ||
        oldDelegate.box.top != box.top ||
        oldDelegate.box.right != box.right ||
        oldDelegate.box.bottom != box.bottom ||
        oldDelegate.color != color ||
        !_sameLandmarks(oldDelegate.landmarks, landmarks);
  }

  static bool _sameLandmarks(
    List<_LandmarkDot> previous,
    List<_LandmarkDot> next,
  ) {
    if (previous.length != next.length) {
      return false;
    }
    for (var index = 0; index < previous.length; index++) {
      final a = previous[index];
      final b = next[index];
      if (a.label != b.label ||
          a.point.x != b.point.x ||
          a.point.y != b.point.y) {
        return false;
      }
    }
    return true;
  }
}

class _CameraBadge extends StatelessWidget {
  const _CameraBadge({
    required this.dot,
    required this.text,
    required this.color,
    this.bordered = false,
  });

  final Color dot;
  final String text;
  final Color color;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: KioskTheme.of(context).background.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(KioskRadii.pill),
        border: bordered ? Border.all(color: KioskTheme.of(context).chipAmberBorder) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: KioskText.style(
              size: 9.5,
              color: color,
              weight: FontWeight.bold,
            ).copyWith(letterSpacing: 1.4),
          ),
        ],
      ),
    );
  }
}

class _RetryButton extends StatelessWidget {
  const _RetryButton({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: const Key('camera-retry'),
      onPressed: () => onRetry(),
      style: FilledButton.styleFrom(
        backgroundColor: KioskTheme.of(context).amber,
        foregroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KioskRadii.pill),
        ),
      ),
      child: const Text('Coba lagi'),
    );
  }
}

class _VisitorCard extends StatelessWidget {
  const _VisitorCard({required this.visitor});

  final VisitorDetail visitor;

  String get _initials {
    final parts = visitor.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return '--';
    }
    if (parts.length == 1) {
      return parts.first.characters.take(2).toString().toUpperCase();
    }
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  KioskStatusTone get _statusTone {
    switch (visitor.status) {
      case VisitStatus.waiting:
        return KioskStatusTone.amber;
      case VisitStatus.checkedIn:
        return KioskStatusTone.success;
      case VisitStatus.checkedOut:
      case VisitStatus.unknown:
        return KioskStatusTone.danger;
    }
  }

  String get _statusLabel {
    switch (visitor.status) {
      case VisitStatus.waiting:
        return 'WAITING';
      case VisitStatus.checkedIn:
        return 'CHECKED IN';
      case VisitStatus.checkedOut:
        return 'CHECKED OUT';
      case VisitStatus.unknown:
        return 'UNKNOWN';
    }
  }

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
            left: 32,
            top: 26,
            child: Text(
              'VISITOR DETAILS',
              style: KioskText.style(
                size: 10.5,
                color: KioskTheme.of(context).amber,
                weight: FontWeight.bold,
              ).copyWith(letterSpacing: 2.6),
            ),
          ),
          if (visitor.levelOneValidation)
            const Positioned(
              right: 32,
              top: 22,
              child: StatusChip(
                label: 'VERIFIED',
                tone: KioskStatusTone.success,
              ),
            ),
          Positioned(
            left: 32,
            top: 68,
            width: 64,
            height: 64,
            child: Container(
              decoration: BoxDecoration(
                color: KioskTheme.of(context).elevated,
                shape: BoxShape.circle,
                border: Border.all(color: KioskTheme.of(context).border, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                _initials,
                style: KioskText.style(
                  size: 20,
                  color: KioskTheme.of(context).amber,
                  weight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Positioned(
            left: 112,
            top: 64,
            width: 360,
            child: Text(
              visitor.name,
              key: const Key('verify-name'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: KioskText.style(
                size: 28,
                color: KioskTheme.of(context).text,
                weight: FontWeight.bold,
              ),
            ),
          ),
          Positioned(
            left: 112,
            top: 102,
            width: 360,
            child: Text(
              visitor.company,
              key: const Key('verify-company'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: KioskText.style(
                size: 15,
                color: KioskTheme.of(context).textSecondary,
              ),
            ),
          ),
          Positioned(
            left: 112,
            top: 128,
            child: StatusChip(label: _statusLabel, tone: _statusTone),
          ),
          Positioned(
            left: 32,
            top: 178,
            right: 32,
            height: 1,
            child: ColoredBox(color: KioskTheme.of(context).borderSoft),
          ),
          Positioned(
            left: 32,
            top: 198,
            right: 32,
            child: _DetailRow(
              label: 'VISIT ID',
              value: visitor.nomorVisit,
              kind: _RowIconKind.id,
              valueKey: const Key('verify-visit-id'),
            ),
          ),
          Positioned(
            left: 32,
            top: 262,
            right: 32,
            height: 1,
            child: ColoredBox(color: KioskTheme.of(context).viewfinderPanel),
          ),
          Positioned(
            left: 32,
            top: 278,
            right: 32,
            child: _DetailRow(
              label: 'PURPOSE',
              value: visitor.visitForDescription,
              kind: _RowIconKind.purpose,
              valueKey: const Key('verify-description'),
            ),
          ),
          Positioned(
            left: 32,
            top: 340,
            right: 32,
            height: 1,
            child: ColoredBox(color: KioskTheme.of(context).viewfinderPanel),
          ),
          const Positioned(
            left: 32,
            top: 356,
            right: 32,
            child: _DetailRow(
              label: 'SITE',
              value: 'AREA31 HQ · Gate A',
              kind: _RowIconKind.site,
              valueKey: Key('verify-site'),
            ),
          ),
          Positioned(
            left: 32,
            top: 414,
            right: 32,
            child: Text(
              'Details from CRM  ·  fetched just now',
              style: KioskText.style(size: 11, color: KioskTheme.of(context).textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

enum _RowIconKind { id, purpose, site }

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.kind,
    required this.valueKey,
  });

  final String label;
  final String value;
  final _RowIconKind kind;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: KioskTheme.of(context).elevated,
            borderRadius: BorderRadius.circular(KioskRadii.icon),
          ),
          child: CustomPaint(
                      painter: _RowIconPainter(
                        kind,
                        color: KioskTheme.of(context).amber,
                      ),
                    ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: KioskText.style(
                  size: 10,
                  color: KioskTheme.of(context).textMuted,
                  weight: FontWeight.bold,
                ).copyWith(letterSpacing: 2),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                key: valueKey,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KioskText.style(
                  size: 16,
                  color: KioskTheme.of(context).text,
                  weight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RowIconPainter extends CustomPainter {
  const _RowIconPainter(this.kind, {required this.color});

  final _RowIconKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dx = (size.width - 20) / 2;
    final dy = (size.height - 20) / 2;
    canvas.save();
    canvas.translate(dx, dy);
    switch (kind) {
      case _RowIconKind.id:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 5, 14, 11),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawLine(const Offset(7, 9), const Offset(13, 9), paint);
        canvas.drawLine(const Offset(7, 12), const Offset(11, 12), paint);
      case _RowIconKind.purpose:
        canvas.drawRect(const Rect.fromLTWH(3, 7, 14, 9), paint);
        canvas.drawLine(const Offset(7, 7), const Offset(7, 4), paint);
        canvas.drawLine(const Offset(7, 4), const Offset(13, 4), paint);
        canvas.drawLine(const Offset(13, 4), const Offset(13, 7), paint);
        canvas.drawLine(const Offset(3, 11), const Offset(17, 11), paint);
      case _RowIconKind.site:
        final path = Path()
          ..moveTo(10, 18)
          ..cubicTo(10, 18, 16, 12, 16, 8)
          ..arcToPoint(
            const Offset(4, 8),
            radius: const Radius.circular(6),
            clockwise: false,
          )
          ..cubicTo(4, 12, 10, 18, 10, 18)
          ..close();
        canvas.drawPath(path, paint);
        canvas.drawCircle(const Offset(10, 8), 1.8, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RowIconPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}

class _ActionIconPainter extends CustomPainter {
  const _ActionIconPainter({required this.checkout, required this.color});

  final bool checkout;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (checkout) {
      final path = Path()
        ..moveTo(4, 4)
        ..lineTo(12, 4)
        ..lineTo(12, 22)
        ..lineTo(4, 22)
        ..close()
        ..moveTo(15, 13)
        ..lineTo(25, 13)
        ..moveTo(21, 9)
        ..lineTo(25, 13)
        ..lineTo(21, 17);
      canvas.drawPath(path, paint);
    } else {
      final path = Path()
        ..moveTo(2, 13)
        ..lineTo(11, 22)
        ..lineTo(26, 3);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ActionIconPainter oldDelegate) =>
      oldDelegate.checkout != checkout || oldDelegate.color != color;
}

class _FaceOvalPainter extends CustomPainter {
  const _FaceOvalPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(size.width / 2, size.height * 0.46),
          width: 300,
          height: 362,
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 14), paint);
        distance += 24;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FaceOvalPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter({required this.top, required this.left, required this.color});

  final bool top;
  final bool left;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final path = Path();
    final x = left ? 1.0 : size.width - 1;
    final y = top ? 1.0 : size.height - 1;
    path.moveTo(x, top ? size.height - 2 : 2);
    path.lineTo(x, y);
    path.lineTo(left ? size.width - 2 : 2, y);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) =>
      oldDelegate.top != top ||
      oldDelegate.left != left ||
      oldDelegate.color != color;
}

class _CancelIconPainter extends CustomPainter {
  const _CancelIconPainter({required this.color});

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
      ..moveTo(size.width * 0.55, size.height * 0.1)
      ..lineTo(size.width * 0.1, size.height * 0.5)
      ..lineTo(size.width * 0.55, size.height * 0.9)
      ..moveTo(size.width * 0.1, size.height * 0.5)
      ..lineTo(size.width * 0.9, size.height * 0.5);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CancelIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
