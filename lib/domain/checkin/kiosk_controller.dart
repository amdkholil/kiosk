import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/async/cancellation.dart';
import '../../core/clock/clock.dart';
import '../../core/config/app_config.dart';
import '../../data/crm/crm_client.dart';
import '../face/face_observation.dart';
import '../face/face_visibility.dart';
import '../face/multi_frame_gate.dart';
import '../face/shadow_mode_recorder.dart';
import 'kiosk_state.dart';
import 'visitor.dart';

enum KioskAction { checkin, checkout }

class KioskController extends ChangeNotifier {
  KioskController({
    required this.config,
    required this.crmClient,
    required this.timeSync,
    required this.policy,
    required this.gate,
    required this.shadowRecorder,
    this.autoReturnEnabled = true,
  });

  final AppConfig config;
  final CrmClient crmClient;
  final TimeSyncService timeSync;
  final FaceVisibilityPolicy policy;
  final MultiFrameGate gate;
  final ShadowModeRecorder shadowRecorder;
  final bool autoReturnEnabled;

  final KioskStateMachine _state = KioskStateMachine();
  final TimestampFormatter _formatter = const TimestampFormatter();
  Timer? _autoReturnTimer;
  CancellationToken? _activeScanToken;

  KioskPhase get phase => _state.phase;
  bool get isBusy =>
      phase == KioskPhase.verifying || phase == KioskPhase.submitting;
  bool get isShadowMode => config.shadowMode;

  VisitorDetail? _visitor;
  VisitorDetail? get visitor => _visitor;

  FaceVisibilityResult? _gateResult;
  FaceVisibilityResult? get gateResult => _gateResult;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _awaitingOverride = false;
  bool get awaitingOverride => _awaitingOverride;

  String? _pendingPhotoBase64;
  String? get pendingPhotoBase64 => _pendingPhotoBase64;

  KioskAction? _lastAction;
  KioskAction? get lastAction => _lastAction;

  String get successMessage => _lastAction == KioskAction.checkout
      ? 'CheckOut Success. Thank you.'
      : 'CheckIn Success. Please continue to your destination.';

  Future<void> scan(String code) async {
    final normalized = code.trim();
    if (normalized.isEmpty) {
      return;
    }
    _cancelAutoReturn();
    if (!_state.canHandle(KioskEvent.qrScanned)) {
      _state.reset();
    }
    _state.handle(KioskEvent.qrScanned);
    _visitor = null;
    _gateResult = null;
    _errorMessage = null;
    _awaitingOverride = false;
    gate.clear();
    _notify();

    final token = CancellationToken();
    _activeScanToken?.cancel();
    _activeScanToken = token;

    try {
      final detail = await crmClient.getVisitorDetail(
        normalized,
        cancelToken: token,
      );
      if (token.isCancelled) {
        return;
      }
      _visitor = detail;
      if (detail.canCheckin) {
        _state.handle(KioskEvent.verifySucceededCheckin);
      } else if (detail.canCheckout) {
        _state.handle(KioskEvent.verifySucceededCheckout);
      } else {
        _state.handle(KioskEvent.verifyDenied);
        _scheduleAutoReturn();
      }
    } on CrmException catch (error) {
      if (error.kind == CrmErrorKind.cancelled) {
        return;
      }
      _errorMessage = _messageFor(error);
      _state.handle(KioskEvent.verifyFailed);
      _scheduleAutoReturn();
    } catch (error) {
      _errorMessage = 'Unexpected error: $error';
      _state.handle(KioskEvent.verifyFailed);
      _scheduleAutoReturn();
    } finally {
      if (identical(_activeScanToken, token)) {
        _activeScanToken = null;
      }
    }
    _notify();
  }

  void requestCheckin() {
    if (_state.handle(KioskEvent.checkinRequested)) {
      _gateResult = null;
      _awaitingOverride = false;
      gate.clear();
      _notify();
    }
  }

  Future<void> requestCheckout() async {
    if (!_state.handle(KioskEvent.checkoutRequested)) {
      return;
    }
    _notify();
    await _submitCheckout();
  }

  Future<void> submitCapture({
    required FaceObservation observation,
    required String photoBase64,
    DateTime? capturedAt,
    double sharpness = 0,
  }) async {
    if (!_state.handle(KioskEvent.captureCompleted)) {
      return;
    }
    _pendingPhotoBase64 = photoBase64;
    _notify();

    final result = policy.evaluate(observation);
    gate.add(
      result,
      at: capturedAt ?? timeSync.now(),
      sharpness: sharpness,
    );
    final decision = gate.decision ?? result;
    _gateResult = decision;

    if (config.shadowMode) {
      shadowRecorder.record(
        nomorVisit: _visitor?.nomorVisit ?? '',
        result: decision,
        at: timeSync.now(),
        wouldBlock: decision.isBlocking,
      );
      _state.handle(KioskEvent.validationPassed);
      _notify();
      await _submitCheckin(photoBase64);
      return;
    }

    switch (decision.decision) {
      case GateDecision.pass:
        _state.handle(KioskEvent.validationPassed);
        _notify();
        await _submitCheckin(photoBase64);
      case GateDecision.warn:
        _awaitingOverride = true;
        _state.handle(KioskEvent.validationWarned);
        _notify();
      case GateDecision.fail:
        _awaitingOverride = false;
        _state.handle(KioskEvent.validationFailed);
        _notify();
    }
  }

  Future<void> overrideAndSubmit({String? photoBase64}) async {
    if (!_awaitingOverride) {
      return;
    }
    if (!_state.handle(KioskEvent.overrideRequested)) {
      return;
    }
    final photo = photoBase64 ?? _pendingPhotoBase64;
    if (photo == null) {
      _failSubmission('Foto check-in tidak tersedia');
      return;
    }
    _awaitingOverride = false;
    final result = _gateResult;
    if (result != null) {
      shadowRecorder.record(
        nomorVisit: _visitor?.nomorVisit ?? '',
        result: result,
        at: timeSync.now(),
        wouldBlock: result.isBlocking,
        overridden: true,
      );
    }
    _notify();
    await _submitCheckin(photo);
  }

  void retryCapture() {
    if (phase != KioskPhase.validating) {
      return;
    }
    _awaitingOverride = false;
    _gateResult = null;
    _pendingPhotoBase64 = null;
    gate.clear();
    _state.handle(KioskEvent.validationFailed);
    _notify();
  }

  void reportCaptureError(String message) {
    if (!_state.canHandle(KioskEvent.captureFailed)) {
      return;
    }
    _errorMessage = message;
    _state.handle(KioskEvent.captureFailed);
    _scheduleAutoReturn();
    _notify();
  }

  Future<void> _submitCheckin(String photoBase64) async {
    final detail = _visitor;
    if (detail == null) {
      _failSubmission('Visitor data is not available');
      return;
    }
    _lastAction = KioskAction.checkin;
    final update = StatusUpdate(
      nomorVisit: detail.nomorVisit,
      status: 'in',
      photoData: photoBase64,
      checkinAt: _formatter.toUtcIso8601(timeSync.now()),
      checkoutAt: '',
    );
    await _submit(update);
  }

  Future<void> _submitCheckout() async {
    final detail = _visitor;
    if (detail == null) {
      _failSubmission('Visitor data is not available');
      return;
    }
    _lastAction = KioskAction.checkout;
    final update = StatusUpdate(
      nomorVisit: detail.nomorVisit,
      status: 'out',
      photoData: detail.photoData,
      checkinAt: detail.checkinAt,
      checkoutAt: _formatter.toUtcIso8601(timeSync.now()),
    );
    await _submit(update);
  }

  Future<void> _submit(StatusUpdate update) async {
    try {
      await crmClient.updateStatus(update);
      _state.handle(KioskEvent.submitSucceeded);
      _scheduleAutoReturn();
    } on CrmException catch (error) {
      _errorMessage = _messageFor(error);
      _state.handle(KioskEvent.submitFailed);
      _scheduleAutoReturn();
    } catch (error) {
      _errorMessage = 'Failed to send status: $error';
      _state.handle(KioskEvent.submitFailed);
      _scheduleAutoReturn();
    }
    _notify();
  }

  void _failSubmission(String message) {
    _errorMessage = message;
    _state.handle(KioskEvent.submitFailed);
    _scheduleAutoReturn();
    _notify();
  }

  void _scheduleAutoReturn() {
    if (!autoReturnEnabled) {
      return;
    }
    _autoReturnTimer?.cancel();
    _autoReturnTimer = Timer(config.idleTimeout, reset);
  }

  void _cancelAutoReturn() {
    _autoReturnTimer?.cancel();
    _autoReturnTimer = null;
  }

  void reset() {
    _cancelAutoReturn();
    _activeScanToken?.cancel();
    _activeScanToken = null;
    _state.reset();
    _visitor = null;
    _gateResult = null;
    _errorMessage = null;
    _awaitingOverride = false;
    _pendingPhotoBase64 = null;
    _lastAction = null;
    gate.clear();
    _notify();
  }

  String _messageFor(CrmException error) {
    switch (error.kind) {
      case CrmErrorKind.timeout:
      case CrmErrorKind.connection:
        return 'Failed Connect to Server [1001] !';
      case CrmErrorKind.http:
        return error.statusCode == 404
            ? 'Data Not Found !'
            : 'Failed to Get Data From Server [1002] !';
      case CrmErrorKind.invalidResponse:
        return 'Failed to Get Data From Server [1003] !';
      case CrmErrorKind.missingCredentials:
        return 'Invalid Configuration !';
      case CrmErrorKind.cancelled:
        return 'Connection Cancelled !';
    }
  }

  void _notify() => notifyListeners();

  @override
  void dispose() {
    _cancelAutoReturn();
    super.dispose();
  }
}
