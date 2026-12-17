import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';
import 'storage.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Paint the logo + buffering bar immediately, before storage is ready.
  runApp(const _BootApp());
  final storageFuture = StorageService.create();
  // Keep the splash up briefly so it reads as a loading state, not a flash.
  await Future<void>.delayed(const Duration(milliseconds: 650));
  final storage = await storageFuture;
  // Fire-and-forget plugin init; AppState will arm/cancel the reminder
  // once the service is ready.
  NotificationService.instance.init();
  runApp(AttendanceApp(storage: storage));
}

class _BootApp extends StatelessWidget {
  const _BootApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BunkSafe',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.sticker(),
      home: const SplashScreen(),
    );
  }
}

class AttendanceApp extends StatelessWidget {
  final StorageService storage;
  const AttendanceApp({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(storage),
      child: MaterialApp(
        title: 'BunkSafe',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.sticker(),
        scrollBehavior: const AppScrollBehavior(),
        home: const HomeScreen(),
      ),
    );
  }
}
