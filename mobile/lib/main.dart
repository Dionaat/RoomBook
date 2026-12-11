import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/api_service.dart';
import 'repositories/room_repository.dart';
import 'viewmodels/auth_viewmodel.dart';

import 'screens/login_screen.dart';
import 'screens/rooms_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final api = ApiService();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiService>.value(value: api),
        Provider<RoomRepository>(create: (_) => RoomRepository(api)),
        ChangeNotifierProvider(create: (_) => AuthViewModel(api)),
      ],
      child: const RoomBookApp(),
    ),
  );
}

class RoomBookApp extends StatelessWidget {
  const RoomBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();

    return MaterialApp(
      key: ValueKey(auth.userId),
      title: 'RoomBook',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4)),
        scaffoldBackgroundColor: const Color(0xFFF7F5FC),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        cardTheme: CardThemeData(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      home: auth.initializing
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : auth.isLoggedIn
          ? const RoomsScreen()
          : const LoginScreen(),
    );
  }
}
