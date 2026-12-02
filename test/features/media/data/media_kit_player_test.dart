import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/media/data/media_kit_player.dart';
import 'package:rebuild_flutter/features/media/domain/kiosk_player.dart';

void main() {
  test('MediaKitPlayer mematuhi port KioskPlayer dan membuat surface lazily',
      () {
    final player = MediaKitPlayer();
    expect(player, isA<KioskPlayer>());
    expect(player.videoSurface, isNull);
  });
}
