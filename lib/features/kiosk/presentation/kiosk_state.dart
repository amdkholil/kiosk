import '../../face/domain/face_visibility.dart';
import '../domain/kiosk_action.dart';
import '../domain/kiosk_state_machine.dart';
import '../domain/visitor.dart';

const Object _unset = Object();

/// Snapshot immutable dari sesi kiosk.
class KioskState {
  const KioskState({
    this.phase = KioskPhase.idle,
    this.visitor,
    this.gateResult,
    this.errorMessage,
    this.awaitingOverride = false,
    this.pendingPhotoBase64,
    this.lastAction,
  });

  final KioskPhase phase;
  final VisitorDetail? visitor;
  final FaceVisibilityResult? gateResult;
  final String? errorMessage;
  final bool awaitingOverride;
  final String? pendingPhotoBase64;
  final KioskAction? lastAction;

  bool get isBusy =>
      phase == KioskPhase.verifying || phase == KioskPhase.submitting;

  String get successMessage => lastAction == KioskAction.checkout
      ? 'CheckOut Success. Thank you.'
      : 'CheckIn Success. Please continue to your destination.';

  KioskState copyWith({
    KioskPhase? phase,
    Object? visitor = _unset,
    Object? gateResult = _unset,
    Object? errorMessage = _unset,
    bool? awaitingOverride,
    Object? pendingPhotoBase64 = _unset,
    Object? lastAction = _unset,
  }) {
    return KioskState(
      phase: phase ?? this.phase,
      visitor: identical(visitor, _unset)
          ? this.visitor
          : visitor as VisitorDetail?,
      gateResult: identical(gateResult, _unset)
          ? this.gateResult
          : gateResult as FaceVisibilityResult?,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
      awaitingOverride: awaitingOverride ?? this.awaitingOverride,
      pendingPhotoBase64: identical(pendingPhotoBase64, _unset)
          ? this.pendingPhotoBase64
          : pendingPhotoBase64 as String?,
      lastAction: identical(lastAction, _unset)
          ? this.lastAction
          : lastAction as KioskAction?,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is KioskState &&
        other.phase == phase &&
        other.visitor == visitor &&
        other.gateResult == gateResult &&
        other.errorMessage == errorMessage &&
        other.awaitingOverride == awaitingOverride &&
        other.pendingPhotoBase64 == pendingPhotoBase64 &&
        other.lastAction == lastAction;
  }

  @override
  int get hashCode => Object.hash(
        phase,
        visitor,
        gateResult,
        errorMessage,
        awaitingOverride,
        pendingPhotoBase64,
        lastAction,
      );
}
