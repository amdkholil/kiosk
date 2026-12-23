import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/ui/theme/kiosk_theme.dart';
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
  @override
  Future<FaceObservation> detect(GrayImage image) async {
    return const FaceObservation(
      faceDetected: true,
      detectionConfidence: 0.9,
      faceSizeRatio: 0.2,
      box: NormalizedBox(left: 0.3, top: 0.2, right: 0.7, bottom: 0.85),
      leftEye: NormalizedPoint(0.42, 0.38),
      rightEye: NormalizedPoint(0.58, 0.38),
      nose: NormalizedPoint(0.5, 0.52),
      mouth: NormalizedPoint(0.5, 0.68),
    );
  }
}

VisitorDetail _visitor(String status) {
  return VisitorDetail.fromJson(<String, dynamic>{
    'nomorvisit': 'V-2026-0192',
    'status': status,
    'levelone_validation': true,
    'company': 'PT Nusantara Digital',
    'name': 'Budi Santoso',
    'visitfordescription': 'Meeting with Engineering Team',
    'photo_data': 'old-photo',
    'checkin_at': '2026-12-02T08:14:00.000Z',
  });
}

Future<void> _loadFonts() async {
  final regular = FontLoader('LiberationSans')
    ..addFont(rootBundle.load('assets/fonts/LiberationSans-Regular.ttf'));
  await regular.load();
  final bold = FontLoader('LiberationSans')
    ..addFont(rootBundle.load('assets/fonts/LiberationSans-Bold.ttf'));
  await bold.load();
}

Widget _host({
  required String status,
  required String label,
  FaceMonitor? faceMonitor,
  bool showLandmarkLabels = false,
  bool showFaceBox = true,
}) {
  return MaterialApp(
    home: KioskTheme(
      mode: KioskBrightness.light,
      child: VerifyScreen(
        visitor: _visitor(status),
        actionLabel: label,
        onAction: () {},
        onCancel: () {},
        faceMonitor: faceMonitor,
        showLandmarkLabels: showLandmarkLabels,
        showFaceBox: showFaceBox,
      ),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget host) async {
  await tester.binding.setSurfaceSize(const Size(768, 1366));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(host);
  await tester.pump();
  final context = tester.element(find.byType(VerifyScreen));
  await tester.runAsync(() async {
    await precacheImage(const AssetImage('assets/logo_header.png'), context);
  });
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('golden verify light check-in', (tester) async {
    await _pump(tester, _host(status: 'waiting', label: 'Check In'));
    await expectLater(
      find.byType(VerifyScreen),
      matchesGoldenFile('goldens/verify_light_checkin.png'),
    );
  });

  testWidgets('golden verify light check-out', (tester) async {
    await _pump(tester, _host(status: 'in', label: 'Check Out'));
    await expectLater(
      find.byType(VerifyScreen),
      matchesGoldenFile('goldens/verify_light_checkout.png'),
    );
  });

  testWidgets('golden verify light landmark labels', (tester) async {
    final monitor = FaceMonitor(
      camera: _FakeCamera(),
      detector: _FakeDetector(),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);
    await _pump(
      tester,
      _host(
        status: 'waiting',
        label: 'Check In',
        faceMonitor: monitor,
        showLandmarkLabels: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await expectLater(
      find.byType(VerifyScreen),
      matchesGoldenFile('goldens/verify_light_landmarks.png'),
    );
  });

  testWidgets('golden verify light box hidden badge live', (tester) async {
    final monitor = FaceMonitor(
      camera: _FakeCamera(),
      detector: _FakeDetector(),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(monitor.dispose);
    await _pump(
      tester,
      _host(
        status: 'waiting',
        label: 'Check In',
        faceMonitor: monitor,
        showLandmarkLabels: true,
        showFaceBox: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await expectLater(
      find.byType(VerifyScreen),
      matchesGoldenFile('goldens/verify_light_no_box.png'),
    );
  });
}
