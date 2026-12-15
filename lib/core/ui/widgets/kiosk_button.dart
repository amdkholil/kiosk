import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';
import '../theme/kiosk_theme.dart';

enum KioskButtonVariant { primary, outline, ghost }

/// Tombol aksi kiosk dengan target sentuh minimal 56 px.
class KioskButton extends StatelessWidget {
  const KioskButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = KioskButtonVariant.primary,
    this.height = 56,
    this.icon,
    this.expand = true,
    this.labelSize = 16,
  });

  final String label;
  final VoidCallback? onPressed;
  final KioskButtonVariant variant;
  final double height;
  final Widget? icon;
  final bool expand;
  final double labelSize;

  @override
  Widget build(BuildContext context) {
    final theme = KioskTheme.of(context);
    final minHeight = height < 56 ? 56.0 : height;
    final radius = BorderRadius.circular(KioskRadii.pill);
    final foreground = switch (variant) {
      KioskButtonVariant.primary => KioskPalette.ink,
      KioskButtonVariant.outline => theme.amberText,
      KioskButtonVariant.ghost => theme.textSecondary,
    };
    final border = switch (variant) {
      KioskButtonVariant.primary => null,
      KioskButtonVariant.outline => theme.amber,
      KioskButtonVariant.ghost => theme.border,
    };
    final gradient = variant == KioskButtonVariant.primary
        ? const LinearGradient(
            colors: <Color>[KioskPalette.amberBright, KioskPalette.amber],
          )
        : null;

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          IconTheme(
            data: IconThemeData(color: foreground, size: 24),
            child: icon!,
          ),
          const SizedBox(width: KioskSpacing.sm),
        ],
        Text(
          label,
          style: TextStyle(
            fontFamily: KioskType.family,
            fontSize: labelSize,
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: Opacity(
        opacity: onPressed == null ? 0.45 : 1,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: radius,
              border: border == null
                  ? null
                  : Border.all(
                      color: border,
                      width: variant == KioskButtonVariant.outline ? 2 : 1,
                    ),
            ),
            child: InkWell(
              borderRadius: radius,
              onTap: onPressed,
              child: SizedBox(
                width: expand ? double.infinity : null,
                height: minHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: KioskSpacing.lg,
                  ),
                  child: Center(child: content),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
