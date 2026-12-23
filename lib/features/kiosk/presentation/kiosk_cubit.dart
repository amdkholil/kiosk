import 'dart:async';

import 'package:bloc/bloc.dart';

import '../../../core/async/cancellation.dart';
import '../../../core/clock/clock.dart';
import '../../../core/config/app_config.dart';
import '../../face/domain/face_observation.dart';
import '../../face/domain/face_visibility.dart';
import '../../face/domain/multi_frame_gate.dart';
import '../../face/domain/shadow_mode_recorder.dart';
import '../data/crm/crm_client.dart';
import '../domain/kiosk_action.dart';
import '../domain/kiosk_state_machine.dart';
import '../domain/visitor.dart';
import 'kiosk_state.dart';

/// State sesi kiosk. Semua transisi masuk lewat [KioskStateMachine], lalu
/// dipancarkan sebagai snapshot immutable.
class KioskCubit extends Cubit<KioskState> {
  KioskCubit({
    required this.config,
    required this.crmClient,
    required this.timeSync,
    required this.policy,
    required this.gate,
    required this.shadowRecorder,
    this.autoReturnEnabled = true,
    this.verifyTimeout = const Duration(seconds: 60),
  }) : super(const KioskState());

  final AppConfig config;
  final CrmClient crmClient;
  final TimeSyncService timeSync;
  final FaceVisibilityPolicy policy;
  final MultiFrameGate gate;
  final ShadowModeRecorder shadowRecorder;
  final bool autoReturnEnabled;
  final Duration verifyTimeout;

  final KioskStateMachine _machine = KioskStateMachine();
  final TimestampFormatter _formatter = const TimestampFormatter();
  Timer? _autoReturnTimer;
  Timer? _verifyTimer;
  CancellationToken? _activeScanToken;
  int _sessionId = 0;

  KioskPhase get phase => state.phase;
  bool get isBusy => state.isBusy;
  VisitorDetail? get visitor => state.visitor;
  FaceVisibilityResult? get gateResult => state.gateResult;
  String? get errorMessage => state.errorMessage;
  bool get awaitingOverride => state.awaitingOverride;
  String? get pendingPhotoBase64 => state.pendingPhotoBase64;
  KioskAction? get lastAction => state.lastAction;
  String get successMessage => state.successMessage;

  Future<void> scan(String code) async {
    final normalized = code.trim();
    if (normalized.isEmpty) {
      return;
    }
    _cancelAutoReturn();
    _cancelVerifyTimer();
    _sessionId++;
    final session = _sessionId;
    if (!_machine.canHandle(KioskEvent.qrScanned)) {
      _machine.reset();
    }
    _machine.handle(KioskEvent.qrScanned);
    gate.clear();
    _emit(
      state.copyWith(
        phase: _machine.phase,
        visitor: null,
        gateResult: null,
        errorMessage: null,
        awaitingOverride: false,
      ),
    );

    final token = CancellationToken();
    _activeScanToken?.cancel();
    _activeScanToken = token;

    try {
      final detail = await crmClient.getVisitorDetail(
        normalized,
        cancelToken: token,
      );
      if (token.isCancelled || session != _sessionId) {
        return;
      }
      if (detail.canCheckin) {
        _machine.handle(KioskEvent.verifySucceededCheckin);
        _scheduleVerifyTimer();
      } else if (detail.canCheckout) {
        _machine.handle(KioskEvent.verifySucceededCheckout);
        _scheduleVerifyTimer();
      } else {
        _machine.handle(KioskEvent.verifyDenied);
        _scheduleAutoReturn();
      }
      _emit(state.copyWith(phase: _machine.phase, visitor: detail));
    } on CrmException catch (error) {
      if (token.isCancelled || session != _sessionId) {
        return;
      }
      if (error.kind == CrmErrorKind.cancelled) {
        return;
      }
      if (error.kind == CrmErrorKind.visitorRejected && error.visitor != null) {
        _machine.handle(KioskEvent.verifyDenied);
        _scheduleAutoReturn();
        _emit(state.copyWith(phase: _machine.phase, visitor: error.visitor));
        return;
      }
      _machine.handle(KioskEvent.verifyFailed);
      _scheduleAutoReturn();
      _emit(
        state.copyWith(phase: _machine.phase, errorMessage: _messageFor(error)),
      );
    } catch (error) {
      if (token.isCancelled || session != _sessionId) {
        return;
      }
      _machine.handle(KioskEvent.verifyFailed);
      _scheduleAutoReturn();
      _emit(
        state.copyWith(
          phase: _machine.phase,
          errorMessage: 'Unexpected error: $error',
        ),
      );
    } finally {
      if (identical(_activeScanToken, token)) {
        _activeScanToken = null;
      }
    }
  }

  void requestCheckin() {
    if (_machine.handle(KioskEvent.checkinRequested)) {
      _cancelVerifyTimer();
      gate.clear();
      _emit(
        state.copyWith(
          phase: _machine.phase,
          gateResult: null,
          awaitingOverride: false,
        ),
      );
    }
  }

  void requestCheckout() {
    if (_machine.handle(KioskEvent.checkoutRequested)) {
      _cancelVerifyTimer();
      gate.clear();
      _emit(
        state.copyWith(
          phase: _machine.phase,
          gateResult: null,
          awaitingOverride: false,
          pendingPhotoBase64: null,
          lastAction: KioskAction.checkout,
        ),
      );
      unawaited(_submitCheckout(null));
    }
  }

  Future<void> submitCapture({
    required FaceObservation observation,
    required String photoBase64,
    DateTime? capturedAt,
    double sharpness = 0,
  }) async {
    if (!_machine.handle(KioskEvent.captureCompleted)) {
      return;
    }
    _cancelVerifyTimer();
    _emit(
      state.copyWith(phase: _machine.phase, pendingPhotoBase64: photoBase64),
    );

    final result = policy.evaluate(observation);
    gate.add(result, at: capturedAt ?? timeSync.now(), sharpness: sharpness);
    final decision = gate.decision ?? result;

    if (config.shadowMode) {
      shadowRecorder.record(
        nomorVisit: state.visitor?.nomorVisit ?? '',
        result: decision,
        at: timeSync.now(),
        wouldBlock: decision.isBlocking,
      );
      _machine.handle(KioskEvent.validationPassed);
      _emit(state.copyWith(phase: _machine.phase, gateResult: decision));
      await _submitCheckin(photoBase64);
      return;
    }

    switch (decision.decision) {
      case GateDecision.pass:
        _machine.handle(KioskEvent.validationPassed);
        _emit(state.copyWith(phase: _machine.phase, gateResult: decision));
        await _submitCheckin(photoBase64);
      case GateDecision.warn:
        _machine.handle(KioskEvent.validationWarned);
        _emit(
          state.copyWith(
            phase: _machine.phase,
            gateResult: decision,
            awaitingOverride: true,
          ),
        );
      case GateDecision.fail:
        _machine.handle(KioskEvent.validationFailed);
        _emit(
          state.copyWith(
            phase: _machine.phase,
            gateResult: decision,
            awaitingOverride: false,
          ),
        );
    }
  }

  Future<void> overrideAndSubmit({String? photoBase64}) async {
    if (!state.awaitingOverride) {
      return;
    }
    if (!_machine.handle(KioskEvent.overrideRequested)) {
      return;
    }
    final photo = photoBase64 ?? state.pendingPhotoBase64;
    if (photo == null) {
      _failSubmission('Foto check-in tidak tersedia');
      return;
    }
    final result = state.gateResult;
    if (result != null) {
      shadowRecorder.record(
        nomorVisit: state.visitor?.nomorVisit ?? '',
        result: result,
        at: timeSync.now(),
        wouldBlock: result.isBlocking,
        overridden: true,
      );
    }
    _emit(state.copyWith(phase: _machine.phase, awaitingOverride: false));
    await _submitCheckin(photo);
  }

  void retryCapture() {
    if (phase != KioskPhase.validating) {
      return;
    }
    gate.clear();
    _machine.handle(KioskEvent.validationFailed);
    _scheduleVerifyTimer();
    _emit(
      state.copyWith(
        phase: _machine.phase,
        awaitingOverride: false,
        gateResult: null,
        pendingPhotoBase64: null,
      ),
    );
  }

  void reportCaptureError(String message) {
    if (!_machine.canHandle(KioskEvent.captureFailed)) {
      return;
    }
    _machine.handle(KioskEvent.captureFailed);
    _scheduleAutoReturn();
    _emit(state.copyWith(phase: _machine.phase, errorMessage: message));
  }

  Future<void> _submitCheckin(String photoBase64) async {
    final detail = state.visitor;
    if (detail == null) {
      _failSubmission('Visitor data is not available');
      return;
    }
    final update = StatusUpdate(
      nomorVisit: detail.nomorVisit,
      status: 'in',
      photoData: photoBase64,
      checkinAt: _formatter.toUtcIso8601(timeSync.now()),
      checkoutAt: '',
    );
    await _submit(update, KioskAction.checkin);
  }

  Future<void> _submitCheckout(String? photoBase64) async {
    final detail = state.visitor;
    if (detail == null) {
      _failSubmission('Visitor data is not available');
      return;
    }
    final update = StatusUpdate(
      nomorVisit: detail.nomorVisit,
      status: 'out',
      photoData: photoBase64,
      checkinAt: detail.checkinAt,
      checkoutAt: _formatter.toUtcIso8601(timeSync.now()),
    );
    await _submit(update, KioskAction.checkout);
  }

  Future<void> _submit(StatusUpdate update, KioskAction action) async {
    final session = _sessionId;
    try {
      await crmClient.updateStatus(update);
      if (session != _sessionId || isClosed) {
        return;
      }
      _machine.handle(KioskEvent.submitSucceeded);
      _scheduleAutoReturn(session);
      _emit(state.copyWith(phase: _machine.phase, lastAction: action));
    } on CrmException catch (error) {
      if (session != _sessionId || isClosed) {
        return;
      }
      _machine.handle(KioskEvent.submitFailed);
      _scheduleAutoReturn(session);
      _emit(
        state.copyWith(
          phase: _machine.phase,
          errorMessage: _messageFor(error),
          lastAction: action,
        ),
      );
    } catch (error) {
      if (session != _sessionId || isClosed) {
        return;
      }
      _machine.handle(KioskEvent.submitFailed);
      _scheduleAutoReturn(session);
      _emit(
        state.copyWith(
          phase: _machine.phase,
          errorMessage: 'Failed to send status: $error',
          lastAction: action,
        ),
      );
    }
  }

  void _failSubmission(String message) {
    _machine.handle(KioskEvent.submitFailed);
    _scheduleAutoReturn();
    _emit(state.copyWith(phase: _machine.phase, errorMessage: message));
  }

  void _scheduleAutoReturn([int? session]) {
    if (!autoReturnEnabled) {
      return;
    }
    final current = session ?? _sessionId;
    _autoReturnTimer?.cancel();
    _autoReturnTimer = Timer(config.idleTimeout, () {
      if (current != _sessionId) {
        return;
      }
      reset();
    });
  }

  void _cancelAutoReturn() {
    _autoReturnTimer?.cancel();
    _autoReturnTimer = null;
  }

  void _scheduleVerifyTimer() {
    if (!autoReturnEnabled) {
      return;
    }
    final current = _sessionId;
    _verifyTimer?.cancel();
    _verifyTimer = Timer(verifyTimeout, () {
      if (current != _sessionId) {
        return;
      }
      if (phase == KioskPhase.checkinReady ||
          phase == KioskPhase.checkoutReady) {
        reset();
      }
    });
  }

  void _cancelVerifyTimer() {
    _verifyTimer?.cancel();
    _verifyTimer = null;
  }

  void reset() {
    _cancelAutoReturn();
    _cancelVerifyTimer();
    _sessionId++;
    _activeScanToken?.cancel();
    _activeScanToken = null;
    _machine.reset();
    gate.clear();
    _emit(const KioskState());
  }

  String _messageFor(CrmException error) {
    switch (error.kind) {
      case CrmErrorKind.timeout:
      case CrmErrorKind.connection:
        return 'Failed Connect to Server [1001] !';
      case CrmErrorKind.http:
        final status = error.statusCode;
        if (status == 400) {
          return 'Permintaan ditolak server [1004] !';
        }
        if (status == 404 || status == 410) {
          return 'Data Not Found !';
        }
        return 'Failed to Get Data From Server [1002] !';
      case CrmErrorKind.invalidResponse:
        return 'Failed to Get Data From Server [1003] !';
      case CrmErrorKind.missingCredentials:
        return 'Invalid Configuration !';
      case CrmErrorKind.cancelled:
        return 'Connection Cancelled !';
      case CrmErrorKind.visitorRejected:
        return 'Permintaan ditolak server [1004] !';
      case CrmErrorKind.visitorNotFound:
        return 'Kode visitor tidak ditemukan.';
      case CrmErrorKind.notAuthenticated:
        return 'Autentikasi perangkat gagal. Hubungi administrator.';
      case CrmErrorKind.restrictedAreaActive:
        return 'Checkout blocked: visitor still has an active restricted area. Check out the restricted area or contact the security officer.';
    }
  }

  void _emit(KioskState next) {
    if (isClosed || next == state) {
      return;
    }
    emit(next);
  }

  @override
  Future<void> close() {
    _cancelAutoReturn();
    _cancelVerifyTimer();
    _activeScanToken?.cancel();
    _activeScanToken = null;
    return super.close();
  }
}
