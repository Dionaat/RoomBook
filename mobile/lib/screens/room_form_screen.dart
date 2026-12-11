
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/room.dart';
import '../repositories/room_repository.dart';

class RoomFormScreen extends StatefulWidget {
  final Room? room;

  const RoomFormScreen({super.key, this.room});

  @override
  State<RoomFormScreen> createState() =>
      _RoomFormScreenState();
}

class _RoomFormScreenState extends State<RoomFormScreen> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController name;
  late final TextEditingController building;
  late final TextEditingController capacity;
  late final TextEditingController equipment;

  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();

    name = TextEditingController(
      text: widget.room?.name,
    );
    building = TextEditingController(
      text: widget.room?.building,
    );
    capacity = TextEditingController(
      text: widget.room?.capacity.toString(),
    );
    equipment = TextEditingController(
      text: widget.room?.equipment,
    );
  }

  @override
  void dispose() {
    name.dispose();
    building.dispose();
    capacity.dispose();
    equipment.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await context.read<RoomRepository>().saveRoom(
        id: widget.room?.id,
        name: name.text.trim(),
        building: building.text.trim(),
        capacity: int.parse(capacity.text),
        equipment: equipment.text.trim().isEmpty
            ? 'Не указано'
            : equipment.text.trim(),
      );

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.room == null
              ? 'Новая аудитория'
              : 'Редактирование',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: formKey,
          child: Column(
            children: [
              TextFormField(
                controller: name,
                enabled: !saving,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Название аудитории',
                  prefixIcon: Icon(Icons.meeting_room),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty
                        ? 'Введите название'
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: building,
                enabled: !saving,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Корпус',
                  prefixIcon: Icon(Icons.apartment),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty
                        ? 'Введите корпус'
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: capacity,
                enabled: !saving,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Вместимость',
                  prefixIcon: Icon(Icons.groups),
                ),
                validator: (v) =>
                    (int.tryParse(v ?? '') ?? 0) <= 0
                        ? 'Введите положительное число'
                        : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: equipment,
                enabled: !saving,
                maxLines: 3,
                maxLength: 255,
                decoration: const InputDecoration(
                  labelText: 'Оборудование',
                  hintText: 'Проектор, компьютеры, доска...',
                  prefixIcon: Icon(Icons.devices),
                ),
              ),
              const SizedBox(height: 16),
              if (error != null)
                Text(
                  error!,
                  style: const TextStyle(
                    color: Colors.red,
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: saving ? null : save,
                  icon: const Icon(Icons.save),
                  label: Text(
                    saving
                        ? 'Сохранение...'
                        : 'Сохранить',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
