import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../repositories/room_repository.dart';

class BookingScreen extends StatefulWidget {
  final int roomId;

  const BookingScreen({super.key, required this.roomId});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  DateTime date = DateTime.now().add(const Duration(days: 1));

  TimeOfDay start = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay end = const TimeOfDay(hour: 12, minute: 0);

  final purpose = TextEditingController();

  bool saving = false;
  String? error;

  @override
  void dispose() {
    purpose.dispose();
    super.dispose();
  }

  DateTime combine(TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> save() async {
    if (!combine(end).isAfter(combine(start))) {
      setState(() {
        error = 'Время окончания должно быть позже начала';
      });
      return;
    }

    if (purpose.text.trim().isEmpty) {
      setState(() => error = 'Укажите цель бронирования');
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await context.read<RoomRepository>().createBooking(
        roomId: widget.roomId,
        start: combine(start),
        end: combine(end),
        purpose: purpose.text.trim(),
      );

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Новое бронирование')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.calendar_month),
              title: const Text('Дата'),
              subtitle: Text(DateFormat('dd.MM.yyyy').format(date)),
              onTap: saving
                  ? null
                  : () async {
                      final result = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );

                      if (result != null && mounted) {
                        setState(() => date = result);
                      }
                    },
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Начало'),
              subtitle: Text(start.format(context)),
              onTap: saving
                  ? null
                  : () async {
                      final result = await showTimePicker(
                        context: context,
                        initialTime: start,
                      );

                      if (result != null && mounted) {
                        setState(() => start = result);
                      }
                    },
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.access_time_filled),
              title: const Text('Окончание'),
              subtitle: Text(end.format(context)),
              onTap: saving
                  ? null
                  : () async {
                      final result = await showTimePicker(
                        context: context,
                        initialTime: end,
                      );

                      if (result != null && mounted) {
                        setState(() => end = result);
                      }
                    },
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: purpose,
            maxLines: 3,
            maxLength: 255,
            decoration: const InputDecoration(
              labelText: 'Цель бронирования',
              hintText: 'Например, консультация',
            ),
          ),
          const SizedBox(height: 16),
          if (error != null)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(error!),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: saving ? null : save,
            icon: const Icon(Icons.event_available),
            label: Text(saving ? 'Бронирование...' : 'Забронировать'),
          ),
        ],
      ),
    );
  }
}
