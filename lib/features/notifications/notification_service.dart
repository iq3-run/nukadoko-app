import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:nukadoko/features/notifications/reminder_plan.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(FlutterLocalNotificationsPlugin()),
);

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
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
  }

  /// Replaces every pending notification with [reminders]. Calls must not
  /// overlap; [init] must have completed.
  Future<void> replaceAll(List<Reminder> reminders) async {
    // Read every time: the user may have travelled since the last call.
    tz.setLocalLocation(tz.getLocation(await _localTimezoneIdentifier()));
    await _plugin.cancelAllPendingNotifications();
    for (final (id, reminder) in reminders.indexed) {
      await _plugin.zonedSchedule(
        id: id,
        title: reminder.title,
        body: reminder.body,
        scheduledDate: tz.TZDateTime.from(reminder.at, tz.local),
        notificationDetails: _details,
        // A few minutes' delay doesn't matter here, so the app doesn't ask
        // for the exact-alarm permission.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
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
