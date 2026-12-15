import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';
import '../theme/kiosk_theme.dart';

/// Kartu permukaan standar kiosk. Warna default mengikuti tema aktif;
/// boleh dioverride untuk permukaan khusus (mis. overlay di atas foto).
class KioskCard extends StatelessWidget {
  const KioskCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(KioskSpacing.xl),
    this.radius = KioskRadii.card,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = KioskTheme.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? theme.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? theme.border, width: 1.5),
      ),
      child: child,
    );
  }
}
