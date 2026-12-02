import 'package:flutter/material.dart';

import '../../../core/ui/canvas/kiosk_canvas.dart';

class CameraPreviewPlaceholder extends StatelessWidget {
  const CameraPreviewPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('camera-preview'),
      width: 480,
      height: 360,
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.photo_camera_outlined,
              size: 64,
              color: Colors.white54,
            ),
            const SizedBox(height: 12),
            Text(
              'Camera preview',
              style: KioskText.style(
                size: 16,
                color: Colors.white54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
