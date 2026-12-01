import 'package:flutter/material.dart';

import '../design/kiosk_canvas.dart';
import '../widgets/kiosk_video.dart';

class IdleScreen extends StatelessWidget {
  const IdleScreen({super.key, this.onClose, this.video, this.manualInput});

  final VoidCallback? onClose;
  final Widget? video;
  final Widget? manualInput;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KioskColors.background,
      body: KioskCanvas(
        onClose: onClose,
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 10,
              top: 5,
              width: 760,
              height: 191,
              child: Image.asset(
                'assets/images/logo_welcome4.png',
                key: const Key('home-logo'),
                fit: BoxFit.fill,
              ),
            ),
            Positioned(
              left: 10,
              top: 190,
              width: 731,
              height: 511,
              child: Stack(
                children: <Widget>[
                  Positioned(
                    left: 10,
                    top: 40,
                    width: 707,
                    height: 401,
                    child: video ?? const KioskVideoPoster(),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 20,
              top: 390,
              width: 731,
              height: 831,
              child: SizedBox(
                key: const Key('home-prompt-box'),
                child: Center(
                  child: Text(
                    'Please Scan your QRCODE',
                    key: const Key('home-prompt'),
                    style: KioskText.style(size: 40, color: KioskColors.yellow),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 200,
              top: 850,
              width: 301,
              height: 401,
              child: Image.asset(
                'assets/images/qrcode.png',
                key: const Key('home-qrcode'),
                fit: BoxFit.fill,
              ),
            ),
            Positioned(
              left: 540,
              top: 900,
              width: 131,
              height: 131,
              child: Image.asset(
                'assets/images/guide.png',
                key: const Key('home-guide'),
                fit: BoxFit.fill,
              ),
            ),
            if (manualInput != null)
              Positioned(
                left: 100,
                top: 1260,
                width: 568,
                height: 80,
                child: manualInput!,
              ),
          ],
        ),
      ),
    );
  }
}
