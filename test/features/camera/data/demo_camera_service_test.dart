import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/camera/data/demo_camera_service.dart';

void main() {
  test('demo camera menghasilkan JPEG dan frame grayscale', () async {
    final service = DemoCameraService();
    addTearDown(service.dispose);

    expect(service.isReady, isTrue);
    final capture = await service.capture();

    expect(capture.photo.mimeType, 'image/jpeg');
    expect(capture.photo.bytes, isNotEmpty);
    expect(capture.photo.bytes[0], 0xFF);
    expect(capture.photo.bytes[1], 0xD8);
    expect(capture.gray!.width, 640);
    expect(capture.gray!.height, 480);
  });
}
