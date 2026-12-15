import 'package:flutter/material.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../core/ui/theme/kiosk_theme.dart';
import 'kiosk_video.dart';

class KioskVideoPlayer extends StatelessWidget {
  const KioskVideoPlayer({super.key, this.controller});

  final VideoController? controller;

  @override
  Widget build(BuildContext context) {
    final current = controller;
    if (current == null) {
      return const KioskVideoPoster();
    }
    return Video(
      controller: current,
      fit: BoxFit.cover,
      fill: KioskTheme.of(context).background,
      controls: NoVideoControls,
    );
  }
}
