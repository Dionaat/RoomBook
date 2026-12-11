import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class CachedRoom {
  final Map<String, dynamic> data;
  final DateTime updatedAt;

  CachedRoom({required this.data, required this.updatedAt});
}

class CacheService {
  static final CacheService instance = CacheService._();

  CacheService._();

  late final Future<Database> _database = _openDatabase();

  Future<Database> _openDatabase() async {
    final path = join(await getDatabasesPath(), 'roombook_cache.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE room_cache (
            account_id INTEGER NOT NULL,
            room_id INTEGER NOT NULL,
            data TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            PRIMARY KEY (account_id, room_id)
          )
        ''');
      },
    );
  }

  Future<void> saveRoom(
    int accountId,
    int roomId,
    Map<String, dynamic> data,
  ) async {
    final db = await _database;

    await db.insert('room_cache', {
      'account_id': accountId,
      'room_id': roomId,
      'data': jsonEncode(data),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<CachedRoom?> getRoom(int accountId, int roomId) async {
    final db = await _database;

    final rows = await db.query(
      'room_cache',
      where: 'account_id = ? AND room_id = ?',
      whereArgs: [accountId, roomId],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    final row = rows.first;

    return CachedRoom(
      data: Map<String, dynamic>.from(jsonDecode(row['data'] as String)),
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
    );
  }

  Future<void> deleteRoom(int accountId, int roomId) async {
    final db = await _database;

    await db.delete(
      'room_cache',
      where: 'account_id = ? AND room_id = ?',
      whereArgs: [accountId, roomId],
    );
  }
}
