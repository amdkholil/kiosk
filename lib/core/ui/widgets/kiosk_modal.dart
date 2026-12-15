import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';
import '../theme/kiosk_theme.dart';

/// Scrim modal yang menyerap sentuhan ke layar dasar.
class KioskScrim extends StatelessWidget {
  const KioskScrim({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.72),
        child: child ?? const SizedBox.expand(),
      ),
    );
  }
}

/// Kartu modal 624 x 420 pada kanvas 768 x 1366.
class KioskModalCard extends StatelessWidget {
  const KioskModalCard({
    super.key,
    required this.child,
    this.width = 624,
    this.height,
  });

  final Widget child;
  final double width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: Container(
        width: width,
        height: height,
        padding: const EdgeInsets.symmetric(
          horizontal: KioskSpacing.xl,
          vertical: KioskSpacing.xl,
        ),
        decoration: BoxDecoration(
          color: KioskTheme.of(context).modalSurface,
          borderRadius: BorderRadius.circular(KioskRadii.card),
          border: Border.all(color: KioskTheme.of(context).border, width: 1.5),
        ),
        child: child,
      ),
    );
  }
}
