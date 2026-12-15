import 'package:flutter/material.dart';

import '../../../../core/ui/canvas/kiosk_canvas.dart';
import '../../../../core/ui/theme/kiosk_theme.dart';
import '../../../../core/ui/widgets/kiosk_button.dart';
import '../../../../core/ui/widgets/kiosk_modal.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../domain/kiosk_action.dart';
import '../../domain/visitor.dart';

/// Modal loading untuk fase verifikasi dan submit.
class LoadingModal extends StatelessWidget {
  const LoadingModal({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return KioskModalCard(
      height: 420,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 88,
            height: 88,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: 1,
                    strokeWidth: 6,
                    color: KioskTheme.of(context).scrim,
                  ),
                ),
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: 0.3,
                    strokeWidth: 6,
                    color: KioskTheme.of(context).amber,
                    strokeCap: StrokeCap.round,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'PLEASE WAIT',
            style: KioskText.style(
              size: 10.5,
              color: KioskTheme.of(context).amber,
              weight: FontWeight.bold,
            ).copyWith(letterSpacing: 2.6),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            style: KioskText.style(
              size: 26,
              color: KioskTheme.of(context).text,
              weight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: KioskText.style(
              size: 14,
              color: KioskTheme.of(context).textSecondary,
            ).copyWith(height: 1.35),
          ),
          const SizedBox(height: 26),
          for (var index = 0; index < 3; index++) ...<Widget>[
            Container(
              height: 10,
              width: index == 1 ? 392 : 480,
              decoration: BoxDecoration(
                color: KioskTheme.of(context).borderSoft,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            if (index < 2) const SizedBox(height: 12),
          ],
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: 0.4,
              minHeight: 4,
              color: KioskTheme.of(context).amber,
              backgroundColor: KioskTheme.of(context).borderSoft,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'This only takes a moment',
            style: KioskText.style(size: 12, color: KioskTheme.of(context).textMuted),
          ),
        ],
      ),
    );
  }
}

/// Modal sukses check-in/check-out.
class SuccessModal extends StatelessWidget {
  const SuccessModal({super.key, this.visitor, this.action, this.timeLabel});

  final VisitorDetail? visitor;
  final KioskAction? action;
  final String? timeLabel;

  bool get _checkout => action == KioskAction.checkout;

  @override
  Widget build(BuildContext context) {
    final name = visitor?.name ?? 'Visitor';
    return KioskModalCard(
      height: 420,
      child: Column(
        children: <Widget>[
          const _StatusIcon(
            tone: KioskStatusTone.success,
            kind: _StatusIconKind.check,
          ),
          const SizedBox(height: 22),
          Text(
            _checkout ? 'CHECK-OUT COMPLETE' : 'CHECK-IN COMPLETE',
            style: KioskText.style(
              size: 10.5,
              color: KioskTheme.of(context).successText,
              weight: FontWeight.bold,
            ).copyWith(letterSpacing: 2.6),
          ),
          const SizedBox(height: 6),
          Text(
            _checkout ? 'Goodbye, $name' : 'Welcome, $name',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: KioskText.style(
              size: 26,
              color: KioskTheme.of(context).text,
              weight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _checkout
                ? 'Your check-out is recorded. Thank you for visiting.'
                : 'Your check-in is recorded. Gate A is open — please proceed.',
            textAlign: TextAlign.center,
            style: KioskText.style(
              size: 14,
              color: KioskTheme.of(context).textSecondary,
            ).copyWith(height: 1.35),
          ),
          const SizedBox(height: 20),
          Container(height: 1, color: KioskTheme.of(context).borderSoft),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _InfoBlock(
                  label: 'VISIT ID',
                  value: visitor?.nomorVisit ?? '-',
                ),
              ),
              Expanded(
                child: _InfoBlock(
                  label: _checkout ? 'CHECK-OUT TIME' : 'CHECK-IN TIME',
                  value: timeLabel ?? _nowLabel(),
                ),
              ),
            ],
          ),
          const Spacer(),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: 0.8,
              minHeight: 4,
              color: KioskTheme.of(context).success,
              backgroundColor: KioskTheme.of(context).borderSoft,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Returning to home shortly',
            style: KioskText.style(size: 12, color: KioskTheme.of(context).textMuted),
          ),
        ],
      ),
    );
  }

  String _nowLabel() {
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

/// Modal akses ditolak.
class DeniedModal extends StatelessWidget {
  const DeniedModal({super.key, this.visitor, required this.onDismiss});

  final VisitorDetail? visitor;
  final VoidCallback onDismiss;

  String get _title {
    final current = visitor;
    if (current == null) {
      return 'Please contact the security officer';
    }
    switch (current.status) {
      case VisitStatus.checkedOut:
        return 'Your visit is already closed';
      case VisitStatus.waiting:
      case VisitStatus.checkedIn:
        return 'Access not allowed';
      case VisitStatus.unknown:
        return 'We could not verify your visit';
    }
  }

  String get _detail {
    final current = visitor;
    if (current == null) {
      return 'We could not match your pass with an active visit.';
    }
    switch (current.status) {
      case VisitStatus.checkedOut:
        return 'Status OUT recorded. Please contact the visitor security officer at the front desk.';
      case VisitStatus.waiting:
      case VisitStatus.checkedIn:
        if (!current.levelOneValidation) {
          return 'Level one validation has not been completed. Please contact the visitor security officer.';
        }
        return 'Your visit has not been validated. Please contact the visitor security officer.';
      case VisitStatus.unknown:
        return 'Your visit status is not recognised. Please contact the visitor security officer.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = visitor;
    return KioskModalCard(
      height: 440,
      child: Column(
        children: <Widget>[
          const _StatusIcon(
            tone: KioskStatusTone.danger,
            kind: _StatusIconKind.cross,
          ),
          const SizedBox(height: 16),
          Text(
            'ACCESS DENIED',
            style: KioskText.style(
              size: 10.5,
              color: KioskTheme.of(context).danger,
              weight: FontWeight.bold,
            ).copyWith(letterSpacing: 2.6),
          ),
          const SizedBox(height: 6),
          Text(
            _title,
            textAlign: TextAlign.center,
            style: KioskText.style(
              size: 24,
              color: KioskTheme.of(context).text,
              weight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _detail,
            textAlign: TextAlign.center,
            style: KioskText.style(
              size: 13,
              color: KioskTheme.of(context).textSecondary,
            ).copyWith(height: 1.3),
          ),
          const SizedBox(height: 12),
          StatusChip(
            label: current == null
                ? 'NO VISIT'
                : 'STATUS · ${current.status.label.toUpperCase()}',
            tone: KioskStatusTone.danger,
          ),
          const Spacer(),
          KioskButton(
            label: 'Back to home',
            variant: KioskButtonVariant.ghost,
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

/// Modal error jaringan, API, atau konfigurasi.
class ErrorModal extends StatelessWidget {
  const ErrorModal({
    super.key,
    required this.message,
    required this.onRetry,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  bool get _configuration =>
      message.toLowerCase().contains('configuration') ||
      message.toLowerCase().contains('konfigurasi');

  bool get _notFound {
    final lower = message.toLowerCase();
    return lower.contains('tidak ditemukan') || lower.contains('not found');
  }

  bool get _restrictedArea {
    final lower = message.toLowerCase();
    return lower.contains('restricted area') ||
        lower.contains('err_restricted');
  }

  bool get _authentication {
    final lower = message.toLowerCase();
    return lower.contains('autentikasi') || lower.contains('authentication');
  }

  bool get _rejected {
    final lower = message.toLowerCase();
    return lower.contains('ditolak') ||
        lower.contains('rejected') ||
        lower.contains('1004');
  }

  bool get _network {
    final lower = message.toLowerCase();
    return lower.contains('connect') ||
        lower.contains('server') ||
        lower.contains('timeout') ||
        lower.contains('1001') ||
        lower.contains('1002') ||
        lower.contains('1003');
  }

  String get _title {
    if (_configuration) {
      return 'Configuration problem';
    }
    if (_authentication) {
      return 'Authentication problem';
    }
    if (_restrictedArea) {
      return 'Checkout blocked';
    }
    if (_notFound) {
      return 'Visitor not found';
    }
    if (_rejected) {
      return 'Request rejected';
    }
    if (_network) {
      return "We couldn't reach the server";
    }
    return 'Something went wrong';
  }

  String get _code {
    if (_configuration) {
      return 'ERR_CONFIG';
    }
    if (_authentication) {
      return 'ERR_AUTH';
    }
    if (_restrictedArea) {
      return 'ERR_RESTRICTED';
    }
    if (_notFound) {
      return 'ERR_NOT_FOUND';
    }
    if (_rejected) {
      return 'ERR_REJECTED';
    }
    if (_network) {
      return 'ERR_NETWORK';
    }
    return 'ERR_UNEXPECTED';
  }

  @override
  Widget build(BuildContext context) {
    return KioskModalCard(
      height: 420,
      child: Column(
        children: <Widget>[
          const _StatusIcon(
            tone: KioskStatusTone.amber,
            kind: _StatusIconKind.warning,
          ),
          const SizedBox(height: 22),
          Text(
            'SYSTEM ERROR',
            style: KioskText.style(
              size: 10.5,
              color: KioskTheme.of(context).amber,
              weight: FontWeight.bold,
            ).copyWith(letterSpacing: 2.6),
          ),
          const SizedBox(height: 6),
          Text(
            _title,
            textAlign: TextAlign.center,
            style: KioskText.style(
              size: 26,
              color: KioskTheme.of(context).text,
              weight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: KioskText.style(
              size: 14,
              color: KioskTheme.of(context).textSecondary,
            ).copyWith(height: 1.35),
          ),
          const SizedBox(height: 14),
          Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: KioskTheme.of(context).background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: KioskTheme.of(context).scrim),
            ),
            alignment: Alignment.center,
            child: Text(
              _code,
              style: KioskText.style(
                size: 11,
                color: KioskTheme.of(context).textMuted,
              ).copyWith(letterSpacing: 0.5),
            ),
          ),
          const Spacer(),
          Row(
            children: <Widget>[
              Expanded(
                child: KioskButton(label: 'Try again', onPressed: onRetry),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: KioskButton(
                  label: 'Back to home',
                  variant: KioskButtonVariant.ghost,
                  onPressed: onDismiss,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: KioskText.style(
            size: 9.5,
            color: KioskTheme.of(context).textMuted,
            weight: FontWeight.bold,
          ).copyWith(letterSpacing: 2),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: KioskText.style(
            size: 15,
            color: KioskTheme.of(context).text,
            weight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

enum _StatusIconKind { check, cross, warning }

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.tone, required this.kind});

  final KioskStatusTone tone;
  final _StatusIconKind kind;

  @override
  Widget build(BuildContext context) {
    final theme = KioskTheme.of(context);
    final (surface, border, color) = switch (tone) {
      KioskStatusTone.success => (
        theme.successSurface,
        theme.successBorder,
        theme.success,
      ),
      KioskStatusTone.danger => (
        theme.dangerSurface,
        theme.dangerBorder,
        theme.danger,
      ),
      KioskStatusTone.amber => (
        theme.chipAmberSurface,
        theme.chipAmberBorder,
        theme.amber,
      ),
    };

    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        color: surface,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 1.5),
      ),
      child: CustomPaint(
        painter: _StatusIconPainter(kind: kind, color: color),
      ),
    );
  }
}

class _StatusIconPainter extends CustomPainter {
  const _StatusIconPainter({required this.kind, required this.color});

  final _StatusIconKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final center = Offset(size.width / 2, size.height / 2);
    switch (kind) {
      case _StatusIconKind.check:
        final path = Path()
          ..moveTo(center.dx - 18, center.dy)
          ..lineTo(center.dx - 5, center.dy + 13)
          ..lineTo(center.dx + 19, center.dy - 13);
        canvas.drawPath(path, paint);
      case _StatusIconKind.cross:
        canvas.drawLine(
          Offset(center.dx - 15, center.dy - 15),
          Offset(center.dx + 15, center.dy + 15),
          paint,
        );
        canvas.drawLine(
          Offset(center.dx + 15, center.dy - 15),
          Offset(center.dx - 15, center.dy + 15),
          paint,
        );
      case _StatusIconKind.warning:
        final path = Path()
          ..moveTo(center.dx, center.dy - 18)
          ..lineTo(center.dx + 18, center.dy + 16)
          ..lineTo(center.dx - 18, center.dy + 16)
          ..close()
          ..moveTo(center.dx, center.dy - 4)
          ..lineTo(center.dx, center.dy + 5)
          ..moveTo(center.dx, center.dy + 10)
          ..lineTo(center.dx, center.dy + 10.5);
        canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StatusIconPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}
