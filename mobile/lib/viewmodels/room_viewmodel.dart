
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/room.dart';
import '../repositories/room_repository.dart';

class RoomViewModel extends ChangeNotifier {
  final RoomRepository repository;

  RoomViewModel(this.repository);

  List<Room> rooms = [];

  String search = '';
  String? error;

  int page = 1;

  bool hasMore = false;
  bool loading = false;
  bool offline = false;

  int _requestId = 0;
  bool _disposed = false;

  Future<void> load({
    bool reset = true,
    String? query,
  }) async {
    if (!reset && (loading || !hasMore)) return;

    final requestId = ++_requestId;
    final queryChanged = query != null && query != search;

    if (query != null) search = query;

    if (queryChanged) {
      rooms = [];
      page = 1;
      hasMore = false;
    }

    final requestedPage = reset ? 1 : page;

    loading = true;
    error = null;

    notifyListeners();

    try {
      final data = await repository.getRooms(
        search: search,
        page: requestedPage,
      );

      if (_disposed || requestId != _requestId) return;

      final items = data['items'] as List<Room>;

      rooms = reset ? items : [...rooms, ...items];

      hasMore = data['has_more'] == true;
      page = requestedPage + 1;
      offline = false;
    } catch (e) {
      if (_disposed || requestId != _requestId) return;

      offline = e is SocketException ||
          e is TimeoutException ||
          e is http.ClientException;

      if (offline) {
        error = rooms.isEmpty
            ? 'Нет соединения с сервером.'
            : 'Нет соединения. Показан ранее '
                'загруженный каталог.';
      } else {
        error = e.toString();
      }
    } finally {
      if (!_disposed && requestId == _requestId) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
