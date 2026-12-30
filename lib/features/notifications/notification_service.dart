import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:nukadoko/features/notifications/reminder_plan.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(FlutterLocalNotificationsPlugin()),
);

enum NotificationAccess {
  full,

  /// Allowed, but the system may deliver them much later than asked.
  delayed,
  blocked,
}

class NotificationService {
  new(this._plugin, {Future<String> Function()? localTimezoneIdentifier})
    : _localTimezoneIdentifier =
          localTimezoneIdentifier ??
          (() async => (await FlutterTimezone.getLocalTimezone()).identifier);

  final FlutterLocalNotificationsPlugin _plugin;
  final Future<String> Function() _localTimezoneIdentifier;

  Future<void> init() async {
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        // Asked for in requestPermissions() instead.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  Future<void> requestPermissions() async {
    await _android?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<NotificationAccess> access() async {
    final android = _android;
    if (android == null) return NotificationAccess.full;
    if (!(await android.areNotificationsEnabled() ?? true)) {
      return NotificationAccess.blocked;
    }
    return await android.canScheduleExactNotifications() ?? true
        ? NotificationAccess.full
        : NotificationAccess.delayed;
  }

  /// Opens the system screen where the user can allow exact alarms.
  Future<void> requestExactAlarms() async {
    await _android?.requestExactAlarmsPermission();
  }

  /// Makes the pending notifications match [reminders]. Those already due at
  /// [now] are left alone if the system hasn't delivered them yet. Calls must
  /// not overlap; [init] must have completed.
  Future<void> replaceAll(List<Reminder> reminders, DateTime now) async {
    // Read every time: the user may have travelled since the last call.
    tz.setLocalLocation(tz.getLocation(await _localTimezoneIdentifier()));

    final wantedIds = {for (final r in reminders) _idOf(r.key)};
    for (final pending in await _plugin.pendingNotificationRequests()) {
      if (!wantedIds.contains(pending.id)) await _plugin.cancel(id: pending.id);
    }

    // Android can hold inexact alarms back for long while the app
    // isn't in use. The permission can be withdrawn at any time.
    final mode = await access() == NotificationAccess.full
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final reminder in reminders) {
      if (!reminder.at.isAfter(now)) continue;
      await _plugin.zonedSchedule(
        id: _idOf(reminder.key),
        title: reminder.title,
        body: reminder.body,
        scheduledDate: tz.TZDateTime.from(reminder.at, tz.local),
        notificationDetails: _details,
        androidScheduleMode: mode,
      );
    }
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'お手入れ・食べごろのお知らせ',
      channelDescription: 'ぬか床のお手入れ時期と、漬け物の食べごろを知らせます',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );
}

/// FNV-1a, cut to the positive 32-bit range the platforms accept. Unlike
/// `hashCode` it is the same in every run, which is needed to recognize what
/// an earlier run scheduled.
int _idOf(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
