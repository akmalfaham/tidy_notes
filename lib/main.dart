import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/settings_provider.dart';
import 'providers/task_provider.dart';
import 'screens/home_screen.dart';
import 'screens/add_edit_task_screen.dart';
import 'screens/get_started_screen.dart';

// ✅ Notifications
import 'services/notification_service.dart';

// ✅ Android Alarm Manager
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ 1. Initialize Android Alarm Manager FIRST
  debugPrint("🚀 [Main] Initializing Android Alarm Manager...");
  final bool alarmInitSuccess = await AndroidAlarmManager.initialize();
  debugPrint("ℹ️ [Main] Alarm Manager initialized: $alarmInitSuccess");

  // ✅ 2. Initialize notifications (Channel created inside service)
  await NotificationService.init();
  await NotificationService.requestPermissions(); // Request permissions on launch

  runApp(const TidyNotesApp());
}

class TidyNotesApp extends StatelessWidget {
  const TidyNotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TaskProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Tidy Notes',
        theme: ThemeData(
          brightness: Brightness.light,
          primarySwatch: Colors.blue,
        ),
        // ✅ Set GetStartedScreen as the first screen
        home: const GetStartedScreen(),
        routes: {
          '/addTask': (context) {
            final selectedDate =
                ModalRoute.of(context)!.settings.arguments as DateTime?;
            return AddEditTaskScreen(
              selectedDate: selectedDate,
            );
          },
          '/home': (context) => const HomeScreen(),
        },
      ),
    );
  }
}