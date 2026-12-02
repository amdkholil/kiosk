import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/clock/clock.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/logging/redacting_logger.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/crm_api.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/dio_transport.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/kiosk_cubit.dart';
import 'package:rebuild_flutter/features/kiosk/domain/kiosk_state_machine.dart';
import 'package:rebuild_flutter/features/face/domain/face_observation.dart';
import 'package:rebuild_flutter/features/face/domain/face_visibility.dart';
import 'package:rebuild_flutter/features/face/domain/multi_frame_gate.dart';
import 'package:rebuild_flutter/features/face/domain/shadow_mode_recorder.dart';

const passObservation = FaceObservation(
  faceDetected: true,
  detectionConfidence: 0.9,
  faceSizeRatio: 0.2,
  leftEye: NormalizedPoint(0.35, 0.4),
  rightEye: NormalizedPoint(0.6, 0.4),
  leftEyeContrast: 0.5,
  rightEyeContrast: 0.5,
  lowerFaceVisibility: 0.9,
);

void main() {
  late HttpServer server;
  late String baseUrl;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    baseUrl = 'http://127.0.0.1:${server.port}/';
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('alur scan -> verifikasi -> gate -> PUT ke CRM', () async {
    final putBodies = <String>[];

    server.listen((request) async {
      if (request.method == 'GET' &&
          request.uri.path == '/visitor/api/detail/V-1') {
        request.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode(<String, dynamic>{
              'nomorvisit': 'V-1',
              'status': 'waiting',
              'levelone_validation': true,
              'company': 'DTP',
              'name': 'Budi',
              'visitfordescription': 'Meeting',
            }),
          );
        await request.response.close();
        return;
      }
      if (request.method == 'PUT' &&
          request.uri.path == '/visitor/api/V-1/status') {
        putBodies.add(await utf8.decoder.bind(request).join());
        request.response.statusCode = 200;
        await request.response.close();
        return;
      }
      request.response.statusCode = 404;
      await request.response.close();
    });

    final config = AppConfig.fromJson(<String, dynamic>{
      'version': 1,
      'crm_base_url': baseUrl,
      'username': 'device',
      'password': 'secret',
      'idle_timeout_ms': 50,
      'min_validation_frames': 1,
      'max_get_retries': 0,
      'request_timeout_ms': 1000,
    });
    final controller = KioskCubit(
      config: config,
      crmClient: CrmApi(
        config: config,
        transport: DioTransport(connectTimeout: const Duration(seconds: 2)),
      ),
      timeSync: TimeSyncService(
        baseClock: FixedClock(DateTime.utc(2026, 1, 1, 10)),
      ),
      policy: FaceVisibilityPolicy(thresholds: config.thresholds),
      gate: MultiFrameGate(
        minSamples: 1,
        window: const Duration(seconds: 5),
      ),
      shadowRecorder: ShadowModeRecorder(logger: RedactingLogger()),
      autoReturnEnabled: false,
    );
    addTearDown(controller.close);

    await controller.scan('V-1');
    expect(controller.phase, KioskPhase.checkinReady);
    expect(controller.visitor?.name, 'Budi');

    controller.requestCheckin();
    expect(controller.phase, KioskPhase.capturing);

    await controller.submitCapture(
      observation: passObservation,
      photoBase64: 'photo-b64',
    );

    expect(controller.phase, KioskPhase.success);
    expect(putBodies, hasLength(1));
    expect(putBodies.single, contains('status=in'));
    expect(putBodies.single, contains('photo_data=photo-b64'));
    expect(putBodies.single, contains('checkin_at='));
  });
}
