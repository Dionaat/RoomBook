class Booking {
  final int id;
  final int roomId;
  final DateTime startAt;
  final DateTime endAt;
  final String purpose;
  final String teacherName;

  Booking({
    required this.id,
    required this.roomId,
    required this.startAt,
    required this.endAt,
    required this.purpose,
    required this.teacherName,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(String value) {
      final date = DateTime.parse(value);

      return date.isUtc || RegExp(r'[+-]\d\d:\d\d$').hasMatch(value)
          ? date.toLocal()
          : DateTime.parse('${value}Z').toLocal();
    }

    return Booking(
      id: json['id'],
      roomId: json['room_id'],
      startAt: parseDate(json['start_at']),
      endAt: parseDate(json['end_at']),
      purpose: json['purpose'],
      teacherName: json['teacher_name'] ?? 'Не указан',
    );
  }
}
