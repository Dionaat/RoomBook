import 'package:flutter_test/flutter_test.dart';

import '../lib/models/booking.dart';

void main() {
  test('Booking parses teacher and dates', () {
    final booking = Booking.fromJson({
      'id': 1,
      'room_id': 10,
      'start_at': '2030-01-10T10:00:00Z',
      'end_at': '2030-01-10T12:00:00Z',
      'purpose': 'Консультация',
      'teacher_name': 'Serov',
    });

    expect(booking.id, 1);
    expect(booking.roomId, 10);
    expect(booking.teacherName, 'Serov');
    expect(booking.purpose, 'Консультация');

    expect(booking.endAt.difference(booking.startAt), const Duration(hours: 2));
  });

  test('Booking supports old cached records', () {
    final booking = Booking.fromJson({
      'id': 2,
      'room_id': 10,
      'start_at': '2030-01-10T12:00:00',
      'end_at': '2030-01-10T14:00:00',
      'purpose': 'Занятие',
    });

    expect(booking.teacherName, 'Не указан');
  });
}
