import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../models/room.dart';
import '../repositories/room_repository.dart';
import '../viewmodels/auth_viewmodel.dart';

import 'booking_screen.dart';
import 'room_form_screen.dart';

class RoomDetailScreen extends StatefulWidget {
  final int roomId;

  const RoomDetailScreen({super.key, required this.roomId});

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  Room? room;
  DateTime? updatedAt;

  bool loading = true;
  bool deleting = false;
  bool offline = false;

  String? error;

  bool get canWrite => !loading && !deleting && !offline;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final accountId = context.read<AuthViewModel>().userId;

      if (accountId == null) {
        throw Exception('Необходима авторизация');
      }

      final result = await context.read<RoomRepository>().getRoomSnapshot(
        widget.roomId,
        accountId,
      );

      if (mounted) {
        setState(() {
          room = result.room;
          offline = result.offline;
          updatedAt = result.updatedAt;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          room = null;
          error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> deleteRoom() async {
    if (!canWrite) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить аудиторию?'),
        content: const Text('Все её бронирования также будут удалены.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => deleting = true);

    try {
      final accountId = context.read<AuthViewModel>().userId;

      await context.read<RoomRepository>().deleteRoom(
        widget.roomId,
        accountId: accountId,
      );

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) {
        setState(() => deleting = false);
      }
    }
  }

  String formatDate(DateTime date) {
    return DateFormat('dd.MM.yyyy HH:mm').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final current = room;

    return Scaffold(
      appBar: AppBar(
        title: Text(current?.name ?? 'Аудитория'),
        actions: [
          if (current != null)
            IconButton(
              tooltip: 'Обновить',
              onPressed: loading || deleting ? null : load,
              icon: const Icon(Icons.refresh),
            ),
          if (current != null)
            IconButton(
              tooltip: 'Поделиться',
              icon: const Icon(Icons.share),
              onPressed: canWrite
                  ? () async {
                      await SharePlus.instance.share(
                        ShareParams(
                          text:
                              '${current.name}\n'
                              '${current.building}\n'
                              'Вместимость: ${current.capacity} мест',
                        ),
                      );
                    }
                  : null,
            ),
          if (current != null)
            IconButton(
              tooltip: 'Редактировать',
              icon: const Icon(Icons.edit),
              onPressed: canWrite
                  ? () async {
                      final changed = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RoomFormScreen(room: current),
                        ),
                      );

                      if (mounted && changed == true) {
                        load();
                      }
                    }
                  : null,
            ),
          if (current != null)
            IconButton(
              tooltip: 'Удалить',
              onPressed: canWrite ? deleteRoom : null,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : current == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 60),
                    const SizedBox(height: 16),
                    Text(error ?? 'Нет данных', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: load,
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (offline)
                  Card(
                    color: Colors.amber.shade100,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.wifi_off),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Офлайн-режим',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Показаны сохранённые данные. '
                            'Редактирование и бронирование '
                            'недоступны.',
                          ),
                          if (updatedAt != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                'Последнее обновление: '
                                '${formatDate(updatedAt!)}',
                              ),
                            ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: load,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Повторить запрос'),
                          ),
                        ],
                      ),
                    ),
                  ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          Icons.meeting_room_rounded,
                          size: 72,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        Text(
                          current.name,
                          style: Theme.of(context).textTheme.headlineSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ListTile(
                          leading: const Icon(Icons.apartment),
                          title: Text(current.building),
                        ),
                        ListTile(
                          leading: const Icon(Icons.groups),
                          title: Text('${current.capacity} мест'),
                        ),
                        ListTile(
                          leading: const Icon(Icons.devices),
                          title: const Text('Оборудование'),
                          subtitle: Text(current.equipment),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  icon: const Icon(Icons.calendar_month),
                  label: const Text('Забронировать'),
                  onPressed: canWrite
                      ? () async {
                          final changed = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BookingScreen(roomId: current.id),
                            ),
                          );

                          if (mounted && changed == true) {
                            load();
                          }
                        }
                      : null,
                ),
                const SizedBox(height: 24),
                Text(
                  'Бронирования',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (current.bookings.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('Бронирований пока нет'),
                    ),
                  ),
                ...current.bookings.map(
                  (booking) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.event_note),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  booking.purpose,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            children: [
                              const Icon(Icons.person_outline, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Преподаватель: '
                                  '${booking.teacherName}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.access_time, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Начало: '
                                  '${formatDate(booking.startAt)}\n'
                                  'Конец: '
                                  '${formatDate(booking.endAt)}',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
