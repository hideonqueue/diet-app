import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/app_database.dart';
import '../models/meal_log.dart';
import '../models/planned_meal.dart';
import 'dietary_checker.dart';
import 'reminder_planner.dart';

/// Meal reminder notifications (Android, iPhone and Mac only).
class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialised = false;

  /// The payload of the last reminder the user tapped ("log" or "plan").
  /// HomeShell listens to this to open the right tab.
  final ValueNotifier<String?> tapped = ValueNotifier<String?>(null);

  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'meal_reminders',
      'Meal reminders',
      channelDescription: 'Reminders to log and plan your meals',
      importance: Importance.defaultImportance,
    ),
    iOS: DarwinNotificationDetails(),
    macOS: DarwinNotificationDetails(),
  );

  Future<void> init() async {
    if (_initialised || !isSupported) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final zone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(zone.identifier));
      } catch (_) {
        // Most users are in Singapore, so that is the safest fallback.
        tz.setLocalLocation(tz.getLocation('Asia/Singapore'));
      }

      const darwin = DarwinInitializationSettings(
        // Asked for when the user turns reminders on, not at startup.
        requestAlertPermission: false,
        requestSoundPermission: false,
        requestBadgePermission: false,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: darwin,
          macOS: darwin,
        ),
        onDidReceiveNotificationResponse: (r) => tapped.value = r.payload,
      );

      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        tapped.value = launch?.notificationResponse?.payload;
      }
      _initialised = true;
    } catch (e) {
      debugPrint('Reminders unavailable: $e');
    }
  }

  /// Asks the user to allow notifications. Returns false if they said no.
  Future<bool> requestPermission() async {
    await init();
    if (!_initialised) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) return await android.requestNotificationsPermission() ?? false;
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true, badge: true) ?? false;
    }
    final mac = _plugin.resolvePlatformSpecificImplementation<
        MacOSFlutterLocalNotificationsPlugin>();
    if (mac != null) {
      return await mac.requestPermissions(alert: true, sound: true, badge: true) ?? false;
    }
    return false;
  }

  /// Rebuilds all reminders for the logged-in user from their settings,
  /// meal plans and today's logged meals.
  Future<void> refresh() async {
    if (!isSupported) return;
    await init();
    if (!_initialised) return;

    final db = AppDatabase.instance;
    final settings = await db.getSettings();
    final now = DateTime.now();

    var reminders = const <PlannedReminder>[];
    if (settings.remindersEnabled) {
      final today = DateTime(now.year, now.month, now.day);
      final plans = <String, List<PlannedMeal>>{};
      // One extra day, for the "plan tomorrow" check on the last day.
      for (var d = 0; d <= ReminderPlanner.days; d++) {
        final day = DateTime(today.year, today.month, today.day + d);
        plans[PlannedMeal.dateKey(day)] = await db.getPlannedMealsForDate(day);
      }
      final logs = await db.getLogsBetween(
          today, DateTime(today.year, today.month, today.day + 1));
      reminders = ReminderPlanner.build(
        settings: settings,
        now: now,
        plansByDay: plans,
        loggedToday: {for (final MealLog l in logs) l.mealType},
        checker: DietaryChecker(await db.getProfile()),
      );
    }

    try {
      await _plugin.cancelAllPendingNotifications();
      for (final r in reminders) {
        await _plugin.zonedSchedule(
          id: r.id,
          scheduledDate: tz.TZDateTime.from(r.when, tz.local),
          notificationDetails: _details,
          // Inexact is fine for meal reminders, and needs no special
          // "exact alarm" permission on Android.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: r.title,
          body: r.body,
          payload: r.payload,
        );
      }
    } catch (e) {
      debugPrint('Could not schedule reminders: $e');
    }
  }

  /// Removes every scheduled reminder (e.g. on logout, so the next person
  /// on the phone doesn't see someone else's meal plan).
  Future<void> cancelAll() async {
    if (!_initialised) return;
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {}
  }
}
