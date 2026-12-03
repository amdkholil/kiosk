import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/kiosk/domain/visitor.dart';

void main() {
  group('VisitorDetail', () {
    test('memetakan status dan validasi', () {
      final waiting = VisitorDetail.fromJson(<String, dynamic>{
        'nomorvisit': 10,
        'status': 'waiting',
        'levelone_validation': 1,
        'company': 'DTP',
        'name': 'Budi',
        'visitfordescription': 'Meeting',
      });

      expect(waiting.nomorVisit, '10');
      expect(waiting.status, VisitStatus.waiting);
      expect(waiting.levelOneValidation, isTrue);
      expect(waiting.canCheckin, isTrue);
      expect(waiting.canCheckout, isFalse);
    });

    test('status in mengizinkan checkout', () {
      final visitor = VisitorDetail.fromJson(<String, dynamic>{
        'nomorvisit': 'V-1',
        'status': 'in',
        'levelone_validation': true,
      });

      expect(visitor.status, VisitStatus.checkedIn);
      expect(visitor.canCheckout, isTrue);
      expect(visitor.canCheckin, isFalse);
    });

    test('path photo tidak dipakai sebagai photoData', () {
      final visitor = VisitorDetail.fromJson(<String, dynamic>{
        'nomorvisit': 'V-4',
        'status': 'in',
        'levelone_validation': true,
        'photo': '1911/a25a280f889344f6b4d6bb16ba71f281.jpg',
      });

      expect(visitor.photoData, isNull);
    });

    test('photo_data base64 tetap dipakai', () {
      final visitor = VisitorDetail.fromJson(<String, dynamic>{
        'nomorvisit': 'V-5',
        'status': 'in',
        'levelone_validation': true,
        'photo_data': 'base64-photo',
      });

      expect(visitor.photoData, 'base64-photo');
    });

    test('status out dan validasi gagal tidak mengizinkan aksi', () {
      final visitor = VisitorDetail.fromJson(<String, dynamic>{
        'nomorvisit': 'V-2',
        'status': 'out',
        'levelone_validation': true,
      });

      expect(visitor.status, VisitStatus.checkedOut);
      expect(visitor.canCheckin, isFalse);
      expect(visitor.canCheckout, isFalse);

      final unvalidated = VisitorDetail.fromJson(<String, dynamic>{
        'nomorvisit': 'V-3',
        'status': 'waiting',
        'levelone_validation': false,
      });
      expect(unvalidated.canCheckin, isFalse);
    });
  });

  test('StatusUpdate menghasilkan field form', () {
    const update = StatusUpdate(
      nomorVisit: 'V-1',
      status: 'in',
      photoData: 'abc',
      checkinAt: '2026-01-01T00:00:00Z',
      checkoutAt: '',
    );

    expect(update.toFormFields(), <String, String>{
      'nomorvisit': 'V-1',
      'status': 'in',
      'photo_data': 'abc',
      'checkin_at': '2026-01-01T00:00:00Z',
      'checkout_at': '',
    });
  });
}
