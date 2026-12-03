enum KioskPhase {
  idle,
  verifying,
  checkinReady,
  checkoutReady,
  capturing,
  validating,
  checkoutCapturing,
  checkoutValidating,
  submitting,
  success,
  denied,
  error,
}

enum KioskEvent {
  qrScanned,
  verifySucceededCheckin,
  verifySucceededCheckout,
  verifyDenied,
  verifyFailed,
  checkinRequested,
  checkoutRequested,
  captureCompleted,
  validationPassed,
  validationWarned,
  validationFailed,
  captureFailed,
  overrideRequested,
  submitSucceeded,
  submitFailed,
  resetToIdle,
}

class KioskStateMachine {
  KioskPhase _phase = KioskPhase.idle;

  KioskPhase get phase => _phase;

  static const Map<KioskPhase, Map<KioskEvent, KioskPhase>> _transitions =
      <KioskPhase, Map<KioskEvent, KioskPhase>>{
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

  bool canHandle(KioskEvent event) =>
      _transitions[_phase]?.containsKey(event) ?? false;

  bool handle(KioskEvent event) {
    final next = _transitions[_phase]?[event];
    if (next == null) {
      return false;
    }
    _phase = next;
    return true;
  }

  void reset() {
    _phase = KioskPhase.idle;
  }
}
