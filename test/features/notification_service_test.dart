import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nukadoko/features/notifications/notification_service.dart';
import 'package:nukadoko/features/notifications/reminder_plan.dart';

const _channel = MethodChannel('dexterous.com/flutter/local_notifications');

// Far ahead: the plugin rejects dates in the past.
final _now = DateTime.utc(2100, 1, 1, 10);

Reminder _reminder(String key, int minutes) => Reminder(
  key: key,
  at: _now.add(Duration(minutes: minutes)),
  title: key,
  body: '',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<int, Map<Object?, Object?>> pending;
  late bool enabled;
  late bool exactAllowed;
  late NotificationService service;

  setUp(() async {
    pending = {};
    enabled = true;
    exactAllowed = true;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          switch (call.method) {
            case 'initialize':
              return true;
            case 'areNotificationsEnabled':
              return enabled;
            case 'canScheduleExactNotifications':
              return exactAllowed;
            case 'pendingNotificationRequests':
              return [
                for (final MapEntry(:key, :value) in pending.entries)
                  {'id': key, 'title': value['title']},
              ];
            case 'cancel':
              pending.remove((call.arguments as Map)['id']);
            case 'zonedSchedule':
              final arguments = call.arguments as Map<Object?, Object?>;
              pending[arguments['id']! as int] = arguments;
          }
          return null;
        });
    service = NotificationService(
      FlutterLocalNotificationsPlugin(),
      localTimezoneIdentifier: () async => 'Asia/Tokyo',
    );
    await service.init();
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  Set<Object?> titles() => {for (final p in pending.values) p['title']};
  Object? modeOf(Map<Object?, Object?> arguments) =>
      (arguments['platformSpecifics']! as Map)['scheduleMode'];

  test('schedules in local time and drops what is no longer wanted', () async {
    await service.replaceAll([_reminder('a', 60), _reminder('b', 90)], _now);
    expect(titles(), {'a', 'b'});
    expect(pending.values.first['timeZoneName'], 'Asia/Tokyo');
    expect(pending.values.first['scheduledDateTime'], '2100-01-01T20:00:00');

    await service.replaceAll([_reminder('b', 90), _reminder('c', 120)], _now);
    expect(titles(), {'b', 'c'});
  });

  test('an undelivered late notification stays; none is added late', () async {
    await service.replaceAll([_reminder('a', 60)], _now);
    final later = _now.add(const Duration(minutes: 70));
    await service.replaceAll([
      _reminder('a', 60),
      _reminder('missed', 65),
    ], later);
    expect(titles(), {'a'});
  });

  test('is exact when allowed, otherwise falls back', () async {
    await service.replaceAll([_reminder('a', 60)], _now);
    expect(modeOf(pending.values.single), 'exactAllowWhileIdle');

    exactAllowed = false;
    expect(await service.access(), NotificationAccess.delayed);
    await service.replaceAll([_reminder('a', 60)], _now);
    expect(modeOf(pending.values.single), 'inexactAllowWhileIdle');

    enabled = false;
    expect(await service.access(), NotificationAccess.blocked);
  });
}
