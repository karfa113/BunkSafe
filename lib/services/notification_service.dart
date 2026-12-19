import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color, TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Local "you still have classes to mark" reminder.
///
/// Re-armed from AppState whenever attendance, the routine or the reminder
/// settings change (or when the app boots).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const int _reminderId = 1001;
  static const int _warningId = 1002;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void>? _initFuture;
  bool _supported = false;

  bool get _platformSupported {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }

  Future<void> init() {
    // Single-flight: all callers await the same in-flight future so a fast
    // second call doesn't race past initialization and silently no-op.
    return _initFuture ??= _doInit();
  }

  Future<void> _doInit() async {
    if (!_platformSupported) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final localName = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(localName));
      } catch (_) {
        // Fall back to UTC if device timezone lookup fails.
      }

      const androidInit = AndroidInitializationSettings('ic_stat_bunksafe');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        const InitializationSettings(android: androidInit, iOS: iosInit),
      );

      await _requestPermissions();
      _supported = true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('NotificationService init failed: $e');
      }
    }
  }

  Future<void> _requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      try {
        await android.requestNotificationsPermission();
      } catch (_) {}
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      try {
        await ios.requestPermissions(alert: true, badge: true, sound: true);
      } catch (_) {}
    }
  }

  /// Serialized so rapid state changes can't leave a stale reminder behind:
  /// every call cancels and reschedules, so the last one must win.
  Future<void> _queue = Future<void>.value();

  /// Schedules today's reminder, or cancels it when there is nothing to mark.
  /// Does nothing when the reminder time has already passed today.
  Future<void> rescheduleReminder({
    required bool enabled,
    required TimeOfDay time,
    required int unmarkedCount,
  }) {
    final next = _queue.then(
      (_) => _reschedule(enabled, time, unmarkedCount),
    );
    _queue = next.catchError((_) {});
    return next;
  }

  Future<void> _reschedule(
    bool enabled,
    TimeOfDay time,
    int unmarkedCount,
  ) async {
    await init();
    if (!_supported) return;

    try {
      await _plugin.cancel(_reminderId);
    } catch (_) {}
    if (!enabled || unmarkedCount <= 0) return;

    final now = tz.TZDateTime.now(tz.local);
    final fireTime = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (!fireTime.isAfter(now)) return;

    final body = unmarkedCount == 1
        ? '1 class is still unmarked today. Tap to mark it.'
        : '$unmarkedCount classes are still unmarked today. Tap to mark them.';

    final androidDetails = AndroidNotificationDetails(
      'bunksafe_daily_reminder',
      'Attendance reminder',
      channelDescription:
          'Reminds you to mark classes that are still unmarked.',
      importance: Importance.high,
      priority: Priority.high,
      color: const Color(0xFFB6F522),
      icon: 'ic_stat_bunksafe',
      largeIcon: DrawableResourceAndroidBitmap('ic_notification_large'),
      styleInformation:
          BigTextStyleInformation(body, contentTitle: 'BunkSafe'),
      category: AndroidNotificationCategory.reminder,
      ticker: 'BunkSafe',
    );
    const iosDetails = DarwinNotificationDetails();
    final details =
        NotificationDetails(android: androidDetails, iOS: iosDetails);

    try {
      await _plugin.zonedSchedule(
        _reminderId,
        'BunkSafe',
        body,
        fireTime,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to schedule attendance reminder: $e');
      }
    }
  }

  /// Immediate warning when one or more subjects drop below their target.
  Future<void> showAttendanceWarning({
    required List<({String subject, double percent, double target})> subjects,
  }) async {
    await init();
    if (!_supported || subjects.isEmpty) return;

    final single = subjects.length == 1;
    final first = subjects.first;
    final title = single
        ? '${first.subject} is below target'
        : '${subjects.length} subjects are below target';
    final body = single
        ? '${first.subject} is at ${first.percent.toStringAsFixed(1)}% - below your ${first.target.toStringAsFixed(0)}% target.'
        : 'Open BunkSafe to see which subjects need attention.';

    final androidDetails = AndroidNotificationDetails(
      'bunksafe_attendance_warning',
      'Attendance warnings',
      channelDescription:
          'Warns you when a subject drops below its attendance target.',
      importance: Importance.high,
      priority: Priority.high,
      color: const Color(0xFFEA5328),
      icon: 'ic_stat_bunksafe',
      largeIcon: DrawableResourceAndroidBitmap('ic_notification_large'),
      styleInformation: InboxStyleInformation(
        subjects
            .map((s) =>
                '${s.subject}: ${s.percent.toStringAsFixed(1)}% · target ${s.target.toStringAsFixed(0)}%')
            .toList(),
        contentTitle: title,
      ),
      category: AndroidNotificationCategory.reminder,
      ticker: 'BunkSafe',
    );
    const iosDetails = DarwinNotificationDetails();
    final details =
        NotificationDetails(android: androidDetails, iOS: iosDetails);

    try {
      await _plugin.show(_warningId, 'BunkSafe', body, details);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to show attendance warning: $e');
      }
    }
  }

  Future<void> cancelAttendanceWarning() async {
    await init();
    if (!_supported) return;
    try {
      await _plugin.cancel(_warningId);
    } catch (_) {}
  }
}
