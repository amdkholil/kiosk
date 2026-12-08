import 'dart:async';

import 'package:flutter/material.dart';

/// Membuka aksi rahasia setelah sejumlah tap dalam jeda tertentu.
class SecretTapDetector extends StatefulWidget {
  const SecretTapDetector({
    super.key,
    required this.child,
    required this.onUnlock,
    this.tapsRequired = 10,
    this.debounce = const Duration(milliseconds: 400),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Widget child;
  final VoidCallback onUnlock;
  final int tapsRequired;
  final Duration debounce;
  final DateTime Function() _now;

  @override
  State<SecretTapDetector> createState() => _SecretTapDetectorState();
}

class _SecretTapDetectorState extends State<SecretTapDetector> {
  int _count = 0;
  DateTime? _lastTap;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  void _onTap() {
    final now = widget._now();
    final last = _lastTap;
    if (last == null || now.difference(last) > widget.debounce) {
      _count = 0;
    }
    _count++;
    _lastTap = now;

    _resetTimer?.cancel();
    _resetTimer = Timer(widget.debounce, _reset);

    if (_count >= widget.tapsRequired) {
      _reset();
      widget.onUnlock();
    }
  }

  void _reset() {
    _count = 0;
    _lastTap = null;
    _resetTimer?.cancel();
    _resetTimer = null;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('secret-tap-detector'),
      behavior: HitTestBehavior.opaque,
      onTap: _onTap,
      child: widget.child,
    );
  }
}
