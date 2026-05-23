import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import '../services/db_helper.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';

// ✅ Top-level function essential for AndroidAlarmManager to execute in the background when app is killed.
@pragma('vm:entry-point')
void alarmCallback(int id) async {
  // 🚩 CRITICAL: This MUST be the first line in the background isolate
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint("⏰ [ALARM ISOLATE] STARTING for Task ID: $id");
  
  try {
    // 💡 1. Initialize notification service in this isolate IMMEDIATELY
    await NotificationService.init();

    // 💡 2. Show "Proof of Life" diagnostic notification (ID 9999 + id)
    // This proves the alarm manager WORKED and reached the Dart isolate.
    await NotificationService.showNotification(
      id: 9999 + id, 
      title: "Alarm Triggered (System)",
      body: "Background process for Task $id is executing.",
    );

    // SPECIAL CASE: Test ID 8888
    if (id == 8888) {
      await NotificationService.showNotification(
        id: 8888,
        title: "Test Alarm",
        body: "Scheduled test alarm fired successfully!",
      );
      return;
    }

    final task = await DBHelper.instance.getTaskById(id);
    
    if (task == null) {
      debugPrint("❌ [ALARM ISOLATE] Task $id NOT FOUND in DB.");
      return;
    }

    debugPrint("ℹ️ [ALARM ISOLATE] task: '${task.title}' (Completed: ${task.isCompleted}, Reminder: ${task.reminderEnabled})");

    // 🚩 Important: Check all conditions before showing notification
    if (task.reminderEnabled && !task.isCompleted && !task.isArchived && !task.isDeleted && task.dueDate != null) {
        // ✅ Buffer check
        if (task.dueDate!.isAfter(DateTime.now().add(const Duration(seconds: -30)))) {
          await NotificationService.showNotification(
            id: id,
            title: 'Task Reminder',
            body: task.title,
          );
          debugPrint("✅ [ALARM ISOLATE] NOTIFICATION SHOWN SUCCESSFULLY.");
        }
    } else {
      debugPrint("ℹ️ [ALARM ISOLATE] SKIPPING: Task state no longer requires notification.");
    }
  } catch (e, stack) {
    debugPrint("❌ [ALARM ISOLATE] CRASH: $e");
    debugPrint(stack.toString());
    
    // Attempt to show crash info to user
    try {
      final errorStr = e.toString();
      await NotificationService.showNotification(
        id: 911,
        title: "Alarm Isolate Error",
        body: errorStr.length > 50 ? errorStr.substring(0, 50) : errorStr,
      );
    } catch (_) {}
  }
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static const String _channelId = 'tidy_notes_alarm_v12'; // ✅ BUMP TO V12
  static const String _channelName = 'Tidy Notes Alarms';
  static const String _channelDescription = 'Critical task reminders and alarms';

  // ✅ Initialize notification service (Safe for background isolates)
  static Future<void> init() async {
    if (_initialized) return;
    
    debugPrint("ℹ️ [NotificationService] Initializing Timezones...");
    tz.initializeTimeZones();
    try {
      // 🚩 Timeout to prevent hanging if channel initialization is slow in background isolate
      final String timeZoneName = await FlutterTimezone.getLocalTimezone()
          .timeout(const Duration(seconds: 2), onTimeout: () => 'UTC');
      
      tz.setLocalLocation(tz.getLocation(timeZoneName));
      debugPrint("✅ [NotificationService] Timezone set: $timeZoneName");
    } catch (e) {
      debugPrint("⚠️ [NotificationService] Timezone fallback to UTC: $e");
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
    
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const settings =
        InitializationSettings(android: androidSettings, iOS: iosSettings);

    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse:
          (NotificationResponse response) async {
        final payload = response.payload;
        if (payload != null) debugPrint('Notification clicked: $payload');
      },
    );

    final androidPlugin =
        _notifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    // Create channel with importance max
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.max,
      playSound: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      sound: RawResourceAndroidNotificationSound('alarm_sound'),
      enableVibration: true,
      showBadge: true,
    );

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(channel);
      debugPrint("✅ [NotificationService] Channel '$_channelId' ensured.");
    }

    _initialized = true;
  }

  // ✅ Request necessary permissions (Call from UI ONLY)
  static Future<void> requestPermissions() async {
    debugPrint("ℹ️ [NotificationService] Requesting permissions...");
    final androidPlugin =
        _notifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    if (await Permission.ignoreBatteryOptimizations.isDenied) {
      await Permission.ignoreBatteryOptimizations.request();
    }

    final iosPlugin = _notifications.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    await iosPlugin?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  // ✅ TEST METHODS for UI
  static Future<void> testInstantNotification() async {
    debugPrint("🚀 [NotificationService] Running INSTANT test...");
    await showNotification(
      id: 9999,
      title: "Test Notification",
      body: "If you see this, the notification system is working!",
    );
  }

  static Future<void> testScheduledAlarm() async {
    final target = DateTime.now().add(const Duration(seconds: 10));
    debugPrint("🚀 [NotificationService] Running 10s ALARM test for $target...");
      await AndroidAlarmManager.oneShotAt(
        target,
        8888,
        alarmCallback,
        exact: true,
        wakeup: true,
        allowWhileIdle: true,
        alarmClock: true, // ✅ Use system alarm clock for extreme precision
      );
  }

  // ✅ Schedule notification (with custom sound + sharp timing via zonedSchedule + AndroidAlarmManager)
  static Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    final now = DateTime.now();
    // ✅ 5-second buffer to prevent immediate firing on launch
    if (scheduledDate.isBefore(now.add(const Duration(seconds: 5)))) {
      debugPrint("⚠️ [NotificationService] Alarm skipped (too close): ID=$id");
      return;
    }

    try {
      debugPrint("⏰ [NotificationService] Scheduling ID: $id at $scheduledDate");

      // 1️⃣ Schedule via AndroidAlarmManager (Primary for Android)
      await AndroidAlarmManager.oneShotAt(
        scheduledDate,
        id,
        alarmCallback,
        exact: true,
        wakeup: true,
        allowWhileIdle: true,
        rescheduleOnReboot: true,
        alarmClock: true, // ✅ Use system alarm clock for extreme precision
      );

      // 2️⃣ Schedule via Flutter Local Notifications (ONLY for iOS)
      if (!Platform.isAndroid) {
        final scheduledTZ = tz.TZDateTime.from(scheduledDate, tz.local);
        await _notifications.zonedSchedule(
          id,
          title,
          body,
          scheduledTZ,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              channelDescription: _channelDescription,
              importance: Importance.max,
              priority: Priority.max, // ✅ Maximum priority for sharp delivery
              playSound: true,
              audioAttributesUsage: AudioAttributesUsage.alarm,
              sound: RawResourceAndroidNotificationSound('alarm_sound'),
              enableVibration: true,
              fullScreenIntent: true,
              category: AndroidNotificationCategory.alarm,
              visibility: NotificationVisibility.public, // ✅ Show on lock screen
              ticker: 'Task Reminder',
            ),
            iOS: DarwinNotificationDetails(
              presentSound: true,
              presentAlert: true,
              presentBadge: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.wallClockTime,
        );
      }
      
      debugPrint("✅ [NotificationService] Alarm ID: $id successfully scheduled.");
    } catch (e) {
      debugPrint('❌ [NotificationService] Final Error scheduling: $e');
    }
  }

  // ✅ Show instant notification (optional)
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    debugPrint("🔔 [NotificationService] SHOWING: ID=$id, Title='$title'");
    try {
      await _notifications.show(
        id,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDescription,
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            audioAttributesUsage: AudioAttributesUsage.alarm, // ✅ Ensure it plays correctly
            sound: RawResourceAndroidNotificationSound('alarm_sound'), // custom sound
            enableVibration: true,
            fullScreenIntent: true,
            category: AndroidNotificationCategory.alarm,
            visibility: NotificationVisibility.public, // ✅ Essential for lock screen
            ticker: 'Task Reminder',
            styleInformation: BigTextStyleInformation(body),
          ),
          iOS: DarwinNotificationDetails(
            presentSound: true,
            presentAlert: true,
            presentBadge: true,
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ [NotificationService] Error showing notification: $e');
    }
  }

  // ✅ Cancel single notification and alarm manager
  static Future<void> cancelNotification(int notificationId) async {
    try {
      await _notifications.cancel(notificationId);
      await AndroidAlarmManager.cancel(notificationId); // Cancel background alarm
    } catch (e) {
      debugPrint('❌ [NotificationService] Error cancelling: $e');
    }
  }

  // ✅ Cancel all notifications
  static Future<void> cancelAllNotifications() async {
    try {
      await _notifications.cancelAll();
    } catch (e) {
      debugPrint('❌ [NotificationService] Error cancelling all: $e');
    }
  }
}