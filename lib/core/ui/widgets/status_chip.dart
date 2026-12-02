import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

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
    final (surface, border, text, dot) = switch (tone) {
      KioskStatusTone.amber => (
          const Color(0xFF2A1F10),
          const Color(0xFF4A3A1E),
          KioskPalette.amber,
          KioskPalette.amber,
        ),
      KioskStatusTone.success => (
          KioskPalette.successSurface,
          KioskPalette.successBorder,
          const Color(0xFF6EE7B7),
          KioskPalette.success,
        ),
      KioskStatusTone.danger => (
          KioskPalette.dangerSurface,
          KioskPalette.dangerBorder,
          KioskPalette.dangerText,
          KioskPalette.danger,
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
