import 'package:flutter_test/flutter_test.dart';

import '../lib/models/room.dart';

void main() {
  test('Room parses JSON correctly', () {
    final room = Room.fromJson({
      'id': 1,
      'name': 'Аудитория 101',
      'building': 'Главный корпус',
      'capacity': 30,
      'equipment': 'Проектор',
      'bookings': [],
    });

    expect(room.id, 1);
    expect(room.name, 'Аудитория 101');
    expect(room.capacity, 30);
    expect(room.equipment, 'Проектор');
    expect(room.bookings, isEmpty);
  });

  test('Room supports missing equipment field', () {
    final room = Room.fromJson({
      'id': 2,
      'name': 'Аудитория 102',
      'building': 'Второй корпус',
      'capacity': 40,
    });

    expect(room.equipment, 'Не указано');
    expect(room.bookings, isEmpty);
  });
}
