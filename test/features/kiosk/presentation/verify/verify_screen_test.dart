import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/ui/widgets/kiosk_button.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_frame.dart';
import 'package:rebuild_flutter/features/camera/domain/camera_service.dart';
import 'package:rebuild_flutter/features/face/domain/face_landmark_detector.dart';
import 'package:rebuild_flutter/features/face/domain/face_monitor.dart';
import 'package:rebuild_flutter/features/face/domain/face_observation.dart';
import 'package:rebuild_flutter/features/face/domain/gray_image.dart';
import 'package:rebuild_flutter/features/kiosk/domain/visitor.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/verify/verify_screen.dart';

class _FakeCamera implements CameraService {
  final ChangeNotifier _notifier = ChangeNotifier();

  @override
  Listenable get listenable => _notifier;

  @override
  bool get isReady => true;

  @override
  bool get isPreviewing => true;

  @override
  Future<void> activatePreview() async {}

  @override
  Future<void> deactivatePreview() async {}

  @override
  String? get errorMessage => null;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> dispose() async {}

  @override
  CameraLiveFrame? latestFrame() => CameraLiveFrame(
    width: 2,
    height: 2,
    rgbaBytes: Uint8List(16)..fillRange(0, 16, 255),
    capturedAt: DateTime.utc(2026, 1, 1),
  );

  @override
  Widget buildPreview() => const SizedBox();

  @override
  Future<CameraCapture> capture({bool includeGray = true}) async => CameraCapture(
    photo: CapturedPhoto(bytes: Uint8List(0), mimeType: 'image/jpeg'),
    gray: GrayImage.filled(width: 2, height: 2, value: 128),
    capturedAt: DateTime.utc(2026, 1, 1),
  );
}

class _FakeDetector implements FaceLandmarkDetector {
  _FakeDetector({required this.faceDetected, this.landmarks = false});

  final bool faceDetected;
  final bool landmarks;

  @override
  Future<FaceObservation> detect(GrayImage image) async {
    return FaceObservation(
      faceDetected: faceDetected,
      detectionConfidence: faceDetected ? 0.9 : 0,
      faceSizeRatio: faceDetected ? 0.2 : 0,
      box: faceDetected
          ? const NormalizedBox(left: 0.1, top: 0.1, right: 0.9, bottom: 0.9)
          : null,
      leftEye: landmarks && faceDetected
          ? const NormalizedPoint(0.35, 0.35)
          : null,
      rightEye: landmarks && faceDetected
          ? const NormalizedPoint(0.65, 0.35)
          : null,
      nose: landmarks && faceDetected
          ? const NormalizedPoint(0.5, 0.55)
          : null,
      mouth: landmarks && faceDetected
          ? const NormalizedPoint(0.5, 0.75)
          : null,
    );
  }
}

VisitorDetail _visitor({String status = 'waiting'}) {
  return VisitorDetail.fromJson(<String, dynamic>{
    'nomorvisit': 'V-2026-0192',
    'status': status,
    'levelone_validation': true,
    'company': 'PT Nusantara Digital',
    'name': 'Budi Santoso',
    'visitfordescription': 'Meeting with Engineering Team',
  });
}

Widget _host({
  String status = 'waiting',
  String actionLabel = 'Check In',
  bool cameraReady = false,
  Widget? preview,
  VoidCallback? onCancel,
  bool hideAction = false,
  bool actionEnabled = true,
  FaceMonitor? faceMonitor,
  bool showLandmarkLabels = false,
  bool showFaceBox = true,
}) {
  return MaterialApp(
    home: VerifyScreen(
      visitor: _visitor(status: status),
      actionLabel: actionLabel,
      onAction: () {},
      cameraReady: cameraReady,
      cameraPreview: preview,
      onCancel: onCancel,
      hideAction: hideAction,
      actionEnabled: actionEnabled,
      faceMonitor: faceMonitor,
      showLandmarkLabels: showLandmarkLabels,
      showFaceBox: showFaceBox,
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget host) async {
  await tester.binding.setSurfaceSize(const Size(768, 1366));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(host);
  await tester.pump();
}

void main() {
  testWidgets('check-in menampilkan detail pengunjung dan CTA Check In', (
    tester,
  ) async {
    await _pump(tester, _host());

    expect(find.byKey(const Key('verify-logo')), findsOneWidget);
    expect(find.byKey(const Key('verify-camera')), findsOneWidget);
    expect(find.byKey(const Key('verify-face-guide')), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('PT Nusantara Digital'), findsOneWidget);
    expect(find.text('WAITING'), findsOneWidget);
    expect(find.byKey(const Key('verify-visit-id')), findsOneWidget);
    expect(find.byKey(const Key('verify-description')), findsOneWidget);
    expect(find.text('Check In'), findsOneWidget);

    final button = tester.getSize(find.byKey(const Key('primary-action')));
    expect(button.height, greaterThanOrEqualTo(56));
    expect(button.height, 88);
  });

  testWidgets('check-out memakai label dan status checked in', (tester) async {
    await _pump(tester, _host(status: 'in', actionLabel: 'Check Out'));

    expect(find.text('Check Out'), findsOneWidget);
    expect(find.text('CHECKED IN'), findsOneWidget);
    expect(find.text('CHECK-OUT'), findsOneWidget);
    expect(find.byKey(const Key('verify-camera')), findsNothing);
    expect(find.text('No photo is taken for check-out.'), findsOneWidget);
    expect(
      find.text('A photo is captured for security verification.'),
      findsNothing,
    );
  });

  testWidgets('kamera belum siap tetap menampilkan panduan oval', (
    tester,
  ) async {
    await _pump(tester, _host(cameraReady: false));

    expect(find.byKey(const Key('verify-face-guide')), findsOneWidget);
    expect(find.text('Camera not ready'), findsOneWidget);
  });

  testWidgets('kamera siap menampilkan preview dan instruksi wajah', (
    tester,
  ) async {
    await _pump(
      tester,
      _host(cameraReady: true, preview: const ColoredBox(color: Colors.teal)),
    );

    expect(find.text('Center your face in the oval'), findsOneWidget);
    expect(find.text('Camera not ready'), findsNothing);
  });
  testWidgets('Cancel tampil, berukuran 56, dan memanggil callback', (
    tester,
  ) async {
    var cancels = 0;
    await _pump(tester, _host(onCancel: () => cancels++));

    final cancel = find.byKey(const Key('cancel-action'));
    expect(cancel, findsOneWidget);
    expect(tester.getSize(cancel).height, 56);
    expect(tester.getSize(cancel).width, 240);

    await tester.tap(cancel);
    expect(cancels, 1);
  });

  testWidgets('Cancel tersembunyi saat aksi utama disembunyikan', (
    tester,
  ) async {
    await _pump(tester, _host(onCancel: () {}, hideAction: true));

    expect(find.byKey(const Key('cancel-action')), findsNothing);
    expect(find.byKey(const Key('primary-action')), findsNothing);
  });

  testWidgets('aksi utama nonaktif tapi Cancel tetap tampil saat kamera belum siap', (
    tester,
  ) async {
    await _pump(
      tester,
      _host(onCancel: () {}, actionEnabled: false),
    );

    final action = tester.widget<KioskButton>(
      find.byKey(const Key('primary-action')),
    );
    expect(action.onPressed, isNull);
    expect(find.byKey(const Key('cancel-action')), findsOneWidget);
  });

  testWidgets('badge menampilkan NO FACE saat wajah tidak terdeteksi', (
    tester,
  ) async {
    final monitor = FaceMonitor(
      camera: _FakeCamera(),
      detector: _FakeDetector(faceDetected: false),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);
    await _pump(
      tester,
      _host(
        cameraReady: true,
        preview: const ColoredBox(color: Colors.black),
        faceMonitor: monitor,
      ),
    );
    await tester.pump(const Duration(milliseconds: 40));

    expect(find.text('NO FACE'), findsOneWidget);
    expect(find.byKey(const Key('live-face-box')), findsNothing);
  });

  testWidgets('badge menampilkan FACE DETECTED saat wajah terdeteksi', (
    tester,
  ) async {
    final monitor = FaceMonitor(
      camera: _FakeCamera(),
      detector: _FakeDetector(faceDetected: true),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);
    await _pump(
      tester,
      _host(
        cameraReady: true,
        preview: const ColoredBox(color: Colors.black),
        faceMonitor: monitor,
      ),
    );
    await tester.pump(const Duration(milliseconds: 40));

    expect(find.text('FACE DETECTED'), findsOneWidget);
    expect(find.byKey(const Key('live-face-box')), findsOneWidget);
  });

  testWidgets('badge statis FACE CHECK tanpa monitor', (tester) async {
    await _pump(tester, _host(cameraReady: true));

    expect(find.text('FACE CHECK'), findsOneWidget);
    expect(find.byKey(const Key('live-face-box')), findsNothing);
  });

  testWidgets('kotak disembunyikan tetapi badge tetap live', (tester) async {
    final monitor = FaceMonitor(
      camera: _FakeCamera(),
      detector: _FakeDetector(faceDetected: true, landmarks: true),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);
    await _pump(
      tester,
      _host(
        cameraReady: true,
        preview: const ColoredBox(color: Colors.black),
        faceMonitor: monitor,
        showLandmarkLabels: true,
        showFaceBox: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 40));

    expect(find.text('FACE DETECTED'), findsOneWidget);
    expect(find.byKey(const Key('live-face-box')), findsNothing);
  });

  testWidgets('label landmark tampil saat setting aktif', (tester) async {
    final monitor = FaceMonitor(
      camera: _FakeCamera(),
      detector: _FakeDetector(faceDetected: true, landmarks: true),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);
    await _pump(
      tester,
      _host(
        cameraReady: true,
        preview: const ColoredBox(color: Colors.black),
        faceMonitor: monitor,
        showLandmarkLabels: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 40));

    expect(find.byKey(const Key('live-face-box')), findsOneWidget);
    expect(monitor.state.leftEye, isNotNull);
    expect(monitor.state.nose, isNotNull);
  });

  testWidgets('label landmark mati secara default', (tester) async {
    final monitor = FaceMonitor(
      camera: _FakeCamera(),
      detector: _FakeDetector(faceDetected: true, landmarks: true),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);
    await _pump(
      tester,
      _host(
        cameraReady: true,
        preview: const ColoredBox(color: Colors.black),
        faceMonitor: monitor,
      ),
    );
    await tester.pump(const Duration(milliseconds: 40));

    expect(find.byKey(const Key('live-face-box')), findsOneWidget);
  });
}
