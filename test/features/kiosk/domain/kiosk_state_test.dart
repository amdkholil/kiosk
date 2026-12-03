import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/kiosk/domain/kiosk_state_machine.dart';

KioskStateMachine machineIn(KioskPhase target) {
  final machine = KioskStateMachine();
  switch (target) {
    case KioskPhase.idle:
      break;
    case KioskPhase.verifying:
      machine.handle(KioskEvent.qrScanned);
    case KioskPhase.checkinReady:
      machine
        ..handle(KioskEvent.qrScanned)
        ..handle(KioskEvent.verifySucceededCheckin);
    case KioskPhase.checkoutReady:
      machine
        ..handle(KioskEvent.qrScanned)
        ..handle(KioskEvent.verifySucceededCheckout);
    case KioskPhase.capturing:
      machine
        ..handle(KioskEvent.qrScanned)
        ..handle(KioskEvent.verifySucceededCheckin)
        ..handle(KioskEvent.checkinRequested);
    case KioskPhase.validating:
      machine
        ..handle(KioskEvent.qrScanned)
        ..handle(KioskEvent.verifySucceededCheckin)
        ..handle(KioskEvent.checkinRequested)
        ..handle(KioskEvent.captureCompleted);
    case KioskPhase.checkoutCapturing:
      machine
        ..handle(KioskEvent.qrScanned)
        ..handle(KioskEvent.verifySucceededCheckout)
        ..handle(KioskEvent.checkoutRequested);
    case KioskPhase.checkoutValidating:
      machine
        ..handle(KioskEvent.qrScanned)
        ..handle(KioskEvent.verifySucceededCheckout)
        ..handle(KioskEvent.checkoutRequested)
        ..handle(KioskEvent.captureCompleted);
    case KioskPhase.submitting:
      machine
        ..handle(KioskEvent.qrScanned)
        ..handle(KioskEvent.verifySucceededCheckin)
        ..handle(KioskEvent.checkinRequested)
        ..handle(KioskEvent.captureCompleted)
        ..handle(KioskEvent.validationPassed);
    case KioskPhase.success:
      machine
        ..handle(KioskEvent.qrScanned)
        ..handle(KioskEvent.verifySucceededCheckin)
        ..handle(KioskEvent.checkinRequested)
        ..handle(KioskEvent.captureCompleted)
        ..handle(KioskEvent.validationPassed)
        ..handle(KioskEvent.submitSucceeded);
    case KioskPhase.denied:
      machine
        ..handle(KioskEvent.qrScanned)
        ..handle(KioskEvent.verifyDenied);
    case KioskPhase.error:
      machine
        ..handle(KioskEvent.qrScanned)
        ..handle(KioskEvent.verifyFailed);
  }
  expect(machine.phase, target);
  return machine;
}

void main() {
  test('state awal adalah idle', () {
    expect(KioskStateMachine().phase, KioskPhase.idle);
  });

  test('alur check-in lengkap', () {
    final machine = KioskStateMachine();

    expect(machine.handle(KioskEvent.qrScanned), isTrue);
    expect(machine.phase, KioskPhase.verifying);
    expect(machine.handle(KioskEvent.verifySucceededCheckin), isTrue);
    expect(machine.phase, KioskPhase.checkinReady);
    expect(machine.handle(KioskEvent.checkinRequested), isTrue);
    expect(machine.phase, KioskPhase.capturing);
    expect(machine.handle(KioskEvent.captureCompleted), isTrue);
    expect(machine.phase, KioskPhase.validating);
    expect(machine.handle(KioskEvent.validationPassed), isTrue);
    expect(machine.phase, KioskPhase.submitting);
    expect(machine.handle(KioskEvent.submitSucceeded), isTrue);
    expect(machine.phase, KioskPhase.success);
    expect(machine.handle(KioskEvent.resetToIdle), isTrue);
    expect(machine.phase, KioskPhase.idle);
  });

  test('alur check-out lengkap', () {
    final machine = machineIn(KioskPhase.checkoutReady);

    expect(machine.handle(KioskEvent.checkoutRequested), isTrue);
    expect(machine.phase, KioskPhase.checkoutCapturing);
    expect(machine.handle(KioskEvent.captureCompleted), isTrue);
    expect(machine.phase, KioskPhase.checkoutValidating);
    expect(machine.handle(KioskEvent.validationPassed), isTrue);
    expect(machine.phase, KioskPhase.submitting);
    expect(machine.handle(KioskEvent.submitSucceeded), isTrue);
    expect(machine.phase, KioskPhase.success);
  });

  test('gate checkout gagal kembali ke checkoutReady', () {
    final machine = machineIn(KioskPhase.checkoutValidating);

    expect(machine.handle(KioskEvent.validationFailed), isTrue);
    expect(machine.phase, KioskPhase.checkoutReady);
  });

  test('event tidak valid ditolak tanpa mengubah state', () {
    final machine = KioskStateMachine();

    expect(machine.handle(KioskEvent.submitSucceeded), isFalse);
    expect(machine.phase, KioskPhase.idle);
    expect(machine.canHandle(KioskEvent.submitSucceeded), isFalse);
    expect(machine.canHandle(KioskEvent.qrScanned), isTrue);
  });

  test('resetToIdle diizinkan dari semua state', () {
    for (final phase in KioskPhase.values) {
      if (phase == KioskPhase.idle) {
        continue;
      }
      final machine = machineIn(phase);
      expect(machine.handle(KioskEvent.resetToIdle), isTrue);
      expect(machine.phase, KioskPhase.idle);
    }
  });

  test('seluruh transisi sesuai tabel yang diharapkan', () {
    const expected = <KioskPhase, Map<KioskEvent, KioskPhase>>{
      KioskPhase.idle: <KioskEvent, KioskPhase>{
        KioskEvent.qrScanned: KioskPhase.verifying,
        KioskEvent.resetToIdle: KioskPhase.idle,
      },
      KioskPhase.verifying: <KioskEvent, KioskPhase>{
        KioskEvent.verifySucceededCheckin: KioskPhase.checkinReady,
        KioskEvent.verifySucceededCheckout: KioskPhase.checkoutReady,
        KioskEvent.verifyDenied: KioskPhase.denied,
        KioskEvent.verifyFailed: KioskPhase.error,
        KioskEvent.resetToIdle: KioskPhase.idle,
      },
      KioskPhase.checkinReady: <KioskEvent, KioskPhase>{
        KioskEvent.checkinRequested: KioskPhase.capturing,
        KioskEvent.validationFailed: KioskPhase.checkinReady,
        KioskEvent.resetToIdle: KioskPhase.idle,
      },
      KioskPhase.checkoutReady: <KioskEvent, KioskPhase>{
        KioskEvent.checkoutRequested: KioskPhase.checkoutCapturing,
        KioskEvent.resetToIdle: KioskPhase.idle,
      },
      KioskPhase.capturing: <KioskEvent, KioskPhase>{
        KioskEvent.captureCompleted: KioskPhase.validating,
        KioskEvent.captureFailed: KioskPhase.error,
        KioskEvent.resetToIdle: KioskPhase.idle,
      },
      KioskPhase.validating: <KioskEvent, KioskPhase>{
        KioskEvent.validationPassed: KioskPhase.submitting,
        KioskEvent.overrideRequested: KioskPhase.submitting,
        KioskEvent.validationWarned: KioskPhase.validating,
        KioskEvent.validationFailed: KioskPhase.checkinReady,
        KioskEvent.captureFailed: KioskPhase.error,
        KioskEvent.resetToIdle: KioskPhase.idle,
      },
      KioskPhase.checkoutCapturing: <KioskEvent, KioskPhase>{
        KioskEvent.captureCompleted: KioskPhase.checkoutValidating,
        KioskEvent.captureFailed: KioskPhase.error,
        KioskEvent.resetToIdle: KioskPhase.idle,
      },
      KioskPhase.checkoutValidating: <KioskEvent, KioskPhase>{
        KioskEvent.validationPassed: KioskPhase.submitting,
        KioskEvent.overrideRequested: KioskPhase.submitting,
        KioskEvent.validationWarned: KioskPhase.checkoutValidating,
        KioskEvent.validationFailed: KioskPhase.checkoutReady,
        KioskEvent.captureFailed: KioskPhase.error,
        KioskEvent.resetToIdle: KioskPhase.idle,
      },
      KioskPhase.submitting: <KioskEvent, KioskPhase>{
        KioskEvent.submitSucceeded: KioskPhase.success,
        KioskEvent.submitFailed: KioskPhase.error,
        KioskEvent.resetToIdle: KioskPhase.idle,
      },
      KioskPhase.success: <KioskEvent, KioskPhase>{
        KioskEvent.resetToIdle: KioskPhase.idle,
      },
      KioskPhase.denied: <KioskEvent, KioskPhase>{
        KioskEvent.resetToIdle: KioskPhase.idle,
      },
      KioskPhase.error: <KioskEvent, KioskPhase>{
        KioskEvent.resetToIdle: KioskPhase.idle,
      },
    };

    for (final phase in KioskPhase.values) {
      for (final event in KioskEvent.values) {
        final machine = machineIn(phase);
        final transition = expected[phase]?[event];
        final accepted = machine.handle(event);
        expect(
          accepted,
          transition != null,
          reason: 'event ${event.name} dari ${phase.name}',
        );
        if (transition != null) {
          expect(
            machine.phase,
            transition,
            reason: 'event ${event.name} dari ${phase.name}',
          );
        } else {
          expect(machine.phase, phase);
        }
      }
    }
  });
}
