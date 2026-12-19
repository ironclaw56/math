import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'study_reminders', 'Study Reminders',
      importance: Importance.defaultImportance, // no sound spam
    ),
    iOS: DarwinNotificationDetails(),
  );

  static const _weeklyMessages = [
    "A short 20-minute session today keeps your concepts fresh.",
    "Pick one topic and solve 5 questions. Small steps add up.",
    "Your next chapter is ready whenever you are.",
    "Consistent practice beats last-minute cramming.",
  ];

  static Future<void> init() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(
        tz.getLocation(await FlutterTimezone.getLocalTimezone()));
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    ));
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // Next given weekday at 7 PM
  static tz.TZDateTime _next(int weekday, {int hour = 19}) {
    var d = tz.TZDateTime.now(tz.local);
    d = tz.TZDateTime(tz.local, d.year, d.month, d.day, hour);
    while (d.weekday != weekday || d.isBefore(tz.TZDateTime.now(tz.local))) {
      d = d.add(const Duration(days: 1));
    }
    return d;
  }

  // Normal days: Tuesday + Saturday, repeats weekly
  static Future<void> scheduleWeekly() async {
    final days = [DateTime.tuesday, DateTime.saturday];
    for (var i = 0; i < days.length; i++) {
      await _plugin.zonedSchedule(
        100 + i,
        'Math Study Reminder',
        _weeklyMessages[i],
        _next(days[i]),
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }
    static Future<bool> isEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool('notifications_enabled') ?? true;
  }

  static Future<void> setEnabled(bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('notifications_enabled', value);
    if (value) {
      await scheduleWeekly();
    } else {
      await cancelAll();
    }
  }

  // Exam countdown: call when user sets exam date
  static Future<void> scheduleExam(DateTime examDate) async {
    final milestones = {
      60: "2 months remaining. Start with Chapter 1 today, a steady start makes the finish easier.",
      45: "45 days to go. Chapter 2 is waiting. Keep your pace consistent.",
      30: "One month left. Aim to finish Chapter 3 this week.",
      14: "Two weeks left. Time to revise what you've covered.",
      7: "Final week. One book can't be covered in a few days, so focus on key chapters and practice questions.",
      3: "3 days left. Revise formulas and solved examples. You can still make it count.",
    };

    int id = 200;
    for (final e in milestones.entries) {
      final d = examDate.subtract(Duration(days: e.key));
      final when = tz.TZDateTime(tz.local, d.year, d.month, d.day, 19);
      if (when.isAfter(tz.TZDateTime.now(tz.local))) {
        await _plugin.zonedSchedule(
          id++, 'Exam Preparation', e.value, when, _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    }
  }

  static Future<void> cancelAll() => _plugin.cancelAll();
}
