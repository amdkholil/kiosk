import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/kiosk/domain/kiosk_action.dart';
import 'package:rebuild_flutter/features/kiosk/domain/kiosk_state_machine.dart';
import 'package:rebuild_flutter/features/kiosk/domain/visitor.dart';
import 'package:rebuild_flutter/features/kiosk/presentation/kiosk_state.dart';

void main() {
  final visitor = VisitorDetail.fromJson(<String, dynamic>{
    'nomorvisit': 'V-1',
    'status': 'waiting',
    'levelone_validation': true,
    'name': 'Budi',
  });

  test('copyWith mempertahankan nilai yang tidak diberikan', () {
    final state = KioskState(
      phase: KioskPhase.checkinReady,
      visitor: visitor,
      errorMessage: 'x',
      pendingPhotoBase64: 'photo',
      lastAction: KioskAction.checkin,
    );

    final next = state.copyWith(awaitingOverride: true);

    expect(next.phase, KioskPhase.checkinReady);
    expect(next.visitor, same(visitor));
    expect(next.errorMessage, 'x');
    expect(next.pendingPhotoBase64, 'photo');
    expect(next.lastAction, KioskAction.checkin);
    expect(next.awaitingOverride, isTrue);
  });

  test('copyWith dapat mengosongkan field nullable', () {
    final state = KioskState(
      visitor: visitor,
      errorMessage: 'x',
      pendingPhotoBase64: 'photo',
      lastAction: KioskAction.checkout,
    );

    final next = state.copyWith(
      visitor: null,
      errorMessage: null,
      pendingPhotoBase64: null,
      lastAction: null,
    );

    expect(next.visitor, isNull);
    expect(next.errorMessage, isNull);
    expect(next.pendingPhotoBase64, isNull);
    expect(next.lastAction, isNull);
  });

  test('dua state dengan isi sama dianggap sama', () {
    final a = KioskState(phase: KioskPhase.denied, visitor: visitor);
    final b = KioskState(phase: KioskPhase.denied, visitor: visitor);

    expect(a, equals(b));
    expect(a.hashCode, b.hashCode);
  });

  test('perubahan fase membuat state berbeda', () {
    expect(
      const KioskState(phase: KioskPhase.idle),
      isNot(const KioskState(phase: KioskPhase.error)),
    );
  });

  test('successMessage mengikuti aksi terakhir', () {
    expect(
      const KioskState(lastAction: KioskAction.checkin).successMessage,
      contains('CheckIn'),
    );
    expect(
      const KioskState(lastAction: KioskAction.checkout).successMessage,
      contains('CheckOut'),
    );
  });
}
