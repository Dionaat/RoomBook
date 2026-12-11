
import 'booking.dart';

class Room {
  final int id;
  final String name;
  final String building;
  final int capacity;
  final String equipment;
  final List<Booking> bookings;

  Room({
    required this.id,
    required this.name,
    required this.building,
    required this.capacity,
    this.equipment = 'Не указано',
    this.bookings = const [],
  });

  factory Room.fromJson(Map<String, dynamic> json) {
    return Room(
      id: json['id'],
      name: json['name'],
      building: json['building'],
      capacity: json['capacity'],
      equipment: json['equipment'] ?? 'Не указано',
      bookings: (json['bookings'] as List? ?? [])
          .map((item) => Booking.fromJson(
                Map<String, dynamic>.from(item),
              ))
          .toList(),
    );
  }
}
