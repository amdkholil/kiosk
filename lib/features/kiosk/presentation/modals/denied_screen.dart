import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/visitor.dart';
import '../../../../core/ui/canvas/kiosk_canvas.dart';

class DeniedScreen extends StatefulWidget {
  const DeniedScreen({
    super.key,
    this.visitor,
    this.onClose,
  });

  final VisitorDetail? visitor;
  final VoidCallback? onClose;

  @override
  State<DeniedScreen> createState() => _DeniedScreenState();
}

class _DeniedScreenState extends State<DeniedScreen> {
  Timer? _timer;
  bool _alternate = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _alternate = !_alternate;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visitor = widget.visitor;
    final statusText = visitor == null
        ? 'Please contact the visitor security officer'
        : 'Your Status is\n${visitor.status.label}';
    final foreground = _alternate ? Colors.white : KioskColors.red;
    final background = _alternate ? KioskColors.red : Colors.white;

    return Scaffold(
      backgroundColor: KioskColors.background,
      body: KioskCanvas(
        onClose: widget.onClose,
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 30,
              top: 350,
              width: 691,
              height: 371,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  color: background,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'Access Denied',
                        key: const Key('denied-title'),
                        style: KioskText.style(
                          size: 60,
                          color: foreground,
                          weight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        statusText,
                        key: const Key('denied-status'),
                        style: KioskText.style(
                          size: 30,
                          color: foreground,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 180,
              top: 850,
              width: 401,
              height: 401,
              child: Image.asset(
                'assets/images/denied_icon.png',
                key: const Key('denied-icon'),
                fit: BoxFit.fill,
              ),
            ),
            Positioned(
              left: 570,
              top: 900,
              width: 131,
              height: 131,
              child: Image.asset(
                'assets/images/guide.png',
                fit: BoxFit.fill,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
