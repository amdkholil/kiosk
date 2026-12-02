import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

/// Kartu permukaan standar kiosk.
class KioskCard extends StatelessWidget {
  const KioskCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(KioskSpacing.xl),
    this.radius = KioskRadii.card,
    this.color = KioskPalette.surface,
    this.borderColor = KioskPalette.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: child,
    );
  }
}
