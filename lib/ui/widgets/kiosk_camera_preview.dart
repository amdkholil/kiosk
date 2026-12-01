import 'package:flutter/material.dart';

import 'camera_preview.dart';

class KioskCameraPreview extends StatelessWidget {
  const KioskCameraPreview({
    super.key,
    this.preview,
    this.ready = false,
  });

  final Widget? preview;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final current = preview;
    if (ready && current != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: 691,
          height: 371,
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: 707,
              height: 401,
              child: current,
            ),
          ),
        ),
      );
    }
    return const FittedBox(
      fit: BoxFit.contain,
      child: CameraPreviewPlaceholder(),
    );
  }
}
