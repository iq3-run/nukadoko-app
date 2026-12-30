import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:nukadoko/core/clock.dart';
import 'package:nukadoko/features/notifications/notification_service.dart';
import 'package:nukadoko/features/notifications/reminder_plan.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

/// Fails writes on demand.
base class FakePreferences extends InMemorySharedPreferencesAsync {
  new([super.data = const {}]) : super.withData();

  bool failWrites = false;

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) {
    if (failWrites) throw Exception('disk full');
    return super.setString(key, value, options);
  }
}

FakePreferences installPreferences([Map<String, Object> data = const {}]) {
  final preferences = FakePreferences({...data});
  SharedPreferencesAsyncPlatform.instance = preferences;
  return preferences;
}

class FakeNotificationService extends NotificationService {
  new() : super(FlutterLocalNotificationsPlugin());

  List<Reminder> pending = const [];
  NotificationAccess currentAccess = NotificationAccess.full;
  int exactAlarmRequests = 0;

  @override
  Future<NotificationAccess> access() async => currentAccess;

  @override
  Future<void> requestExactAlarms() async => exactAlarmRequests++;

  @override
  Future<void> init() async {}

  @override
  Future<void> requestPermissions() async {}

  @override
  Future<void> replaceAll(List<Reminder> reminders, DateTime now) async =>
      pending = [
        for (final r in reminders)
          if (r.at.isAfter(now)) r,
      ];
}

List<Override> testOverrides({
  required DateTime Function() clock,
  FakeNotificationService? notifications,
}) => [
  clockProvider.overrideWithValue(clock),
  notificationServiceProvider.overrideWithValue(
    notifications ?? FakeNotificationService(),
  ),
];
