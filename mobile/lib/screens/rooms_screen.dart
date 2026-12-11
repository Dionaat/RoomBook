import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../repositories/room_repository.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/room_viewmodel.dart';

import 'room_detail_screen.dart';
import 'room_form_screen.dart';

class RoomsScreen extends StatelessWidget {
  const RoomsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RoomViewModel(context.read<RoomRepository>())..load(),
      child: const RoomsBody(),
    );
  }
}

class RoomsBody extends StatelessWidget {
  const RoomsBody({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RoomViewModel>();
    final auth = context.watch<AuthViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('RoomBook'),
        actions: [
          IconButton(
            tooltip: 'Выйти',
            onPressed: auth.loading
                ? null
                : () async {
                    try {
                      await auth.logout();
                    } catch (_) {
                      // Локальная сессия всё равно очищается.
                    }
                  },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final changed = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const RoomFormScreen()),
          );

          if (context.mounted && changed == true) {
            vm.load();
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Добавить'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(child: Icon(Icons.person)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Преподаватель'),
                      Text(
                        auth.username ?? '',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Аудитории',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Поиск аудитории',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => vm.load(query: value),
            ),
            const SizedBox(height: 16),
            if (vm.error != null)
              Column(
                children: [
                  Text(vm.error!),
                  TextButton(
                    onPressed: () => vm.load(),
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            Expanded(
              child: vm.loading && vm.rooms.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : vm.rooms.isEmpty
                  ? const Center(child: Text('Аудитории не найдены'))
                  : RefreshIndicator(
                      onRefresh: () => vm.load(),
                      child: ListView.builder(
                        padding: const EdgeInsets.only(bottom: 80),
                        itemCount: vm.rooms.length + 1,
                        itemBuilder: (context, index) {
                          if (index == vm.rooms.length) {
                            if (vm.loading) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            return vm.hasMore
                                ? TextButton(
                                    onPressed: () => vm.load(reset: false),
                                    child: const Text('Загрузить ещё'),
                                  )
                                : const SizedBox.shrink();
                          }

                          final room = vm.rooms[index];

                          return Card(
                            child: ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.meeting_room),
                              ),
                              title: Text(room.name),
                              subtitle: Text(
                                '${room.building}\n'
                                '${room.capacity} мест',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        RoomDetailScreen(roomId: room.id),
                                  ),
                                );

                                if (context.mounted) {
                                  vm.load();
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
