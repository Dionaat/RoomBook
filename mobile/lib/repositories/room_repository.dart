import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/room.dart';
import '../services/api_service.dart';
import '../services/cache_service.dart';

class RoomSnapshot {
  final Room room;
  final bool offline;
  final DateTime updatedAt;

  RoomSnapshot({
    required this.room,
    required this.offline,
    required this.updatedAt,
  });
}

class RoomRepository {
  final ApiService api;

  final cache = CacheService.instance;

  RoomRepository(this.api);

  Future<Map<String, dynamic>> getRooms({
    String search = '',
    int page = 1,
  }) async {
    final encoded = Uri.encodeQueryComponent(search);

    final data = await api.request(
      'GET',
      '/rooms?search=$encoded&page=$page&page_size=10',
    );

    return {
      'items': (data['items'] as List)
          .map((e) => Room.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      'has_more': data['has_more'],
    };
  }

  Future<Room> getRoom(int id) async {
    final data = await api.request('GET', '/rooms/$id');

    return Room.fromJson(Map<String, dynamic>.from(data));
  }

  Future<RoomSnapshot> getRoomSnapshot(int id, int accountId) async {
    final token = api.token;

    void checkSession() {
      if (token == null || api.token != token) {
        throw ApiException(401, 'Сессия изменилась');
      }
    }

    checkSession();

    try {
      final response = await api.request('GET', '/rooms/$id');

      checkSession();

      final data = Map<String, dynamic>.from(response);
      final room = Room.fromJson(data);

      if (data['owner_id'] != accountId) {
        throw ApiException(404, 'Аудитория недоступна');
      }

      try {
        await cache.saveRoom(accountId, id, data);
      } catch (_) {
        // Ошибка кеша не мешает просмотру онлайн.
      }

      checkSession();

      return RoomSnapshot(
        room: room,
        offline: false,
        updatedAt: DateTime.now(),
      );
    } catch (e) {
      if (e is ApiException && e.statusCode == 404) {
        await cache.deleteRoom(accountId, id);
        rethrow;
      }

      final networkError =
          e is TimeoutException ||
          e is SocketException ||
          e is http.ClientException;

      if (!networkError) rethrow;

      checkSession();

      final cached = await cache.getRoom(accountId, id);

      checkSession();

      if (cached == null) {
        throw Exception('Нет соединения. Сохранённая карточка отсутствует.');
      }

      return RoomSnapshot(
        room: Room.fromJson(cached.data),
        offline: true,
        updatedAt: cached.updatedAt,
      );
    }
  }


  Future<void> saveRoom({
    int? id,
    required String name,
    required String building,
    required int capacity,
    String equipment = 'Не указано',
  }) async {
    await api.request(
      id == null ? 'POST' : 'PATCH',
      id == null ? '/rooms' : '/rooms/$id',
      body: {
        'name': name,
        'building': building,
        'capacity': capacity,
        'equipment': equipment,
      },
    );
  }


  Future<void> deleteRoom(int id, {int? accountId}) async {
    await api.request('DELETE', '/rooms/$id');

    if (accountId != null) {
      try {
        await cache.deleteRoom(accountId, id);
      } catch (_) {}
    }
  }

  Future<void> createBooking({
    required int roomId,
    required DateTime start,
    required DateTime end,
    required String purpose,
  }) async {
    await api.request(
      'POST',
      '/rooms/$roomId/bookings',
      body: {
        'start_at': start.toUtc().toIso8601String(),
        'end_at': end.toUtc().toIso8601String(),
        'purpose': purpose,
      },
    );
  }
}
