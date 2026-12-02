import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/ui/theme/design_tokens.dart';

double _luminance(Color color) {
  double channel(double value) {
    return value <= 0.03928
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('teks utama memenuhi kontras 4.5:1', () {
    expect(
      _contrast(KioskPalette.text, KioskPalette.background),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(KioskPalette.text, KioskPalette.surface),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('teks sekunder dan muted memenuhi kontras 4.5:1', () {
    expect(
      _contrast(KioskPalette.textSecondary, KioskPalette.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(KioskPalette.textMuted, KioskPalette.surface),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('teks di atas amber memenuhi kontras 4.5:1', () {
    expect(
      _contrast(KioskPalette.ink, KioskPalette.amber),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(KioskPalette.amber, KioskPalette.surface),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('warna status memenuhi kontras 4.5:1 pada permukaannya', () {
    expect(
      _contrast(KioskPalette.success, KioskPalette.successSurface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(KioskPalette.danger, KioskPalette.dangerSurface),
      greaterThanOrEqualTo(4.5),
    );
  });
}
