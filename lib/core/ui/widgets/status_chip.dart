import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';
import '../theme/kiosk_theme.dart';

enum KioskStatusTone { amber, success, danger }

/// Chip status dengan titik warna dan label.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.tone = KioskStatusTone.amber,
  });

  final String label;
  final KioskStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = KioskTheme.of(context);
    final (surface, border, text, dot) = switch (tone) {
      KioskStatusTone.amber => (
        theme.chipAmberSurface,
        theme.chipAmberBorder,
        theme.amberText,
        theme.amberText,
      ),
      KioskStatusTone.success => (
        theme.successSurface,
        theme.successBorder,
        theme.successText,
        theme.success,
      ),
      KioskStatusTone.danger => (
        theme.dangerSurface,
        theme.dangerBorder,
        theme.dangerText,
        theme.danger,
      ),
    };

    return Container(
      constraints: const BoxConstraints(minHeight: 30),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(KioskRadii.pill),
        border: Border.all(color: border),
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
            label,
            style: TextStyle(
              fontFamily: KioskType.family,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: text,
            ),
          ),
        ],
      ),
    );
  }
}
