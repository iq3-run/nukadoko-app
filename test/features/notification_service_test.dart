import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nukadoko/features/notifications/notification_service.dart';
import 'package:nukadoko/features/notifications/reminder_plan.dart';

const _channel = MethodChannel('dexterous.com/flutter/local_notifications');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('replaceAll clears pending notifications, then schedules', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call);
          return call.method == 'initialize' ? true : null;
        });

    final service = NotificationService(
      FlutterLocalNotificationsPlugin(),
      localTimezoneIdentifier: () async => 'Asia/Tokyo',
    );
    await service.init();
    calls.clear();
    // Far ahead: the plugin rejects dates in the past.
    final at = DateTime.utc(2100, 1, 1, 11);
    await service.replaceAll([
      Reminder(at: at, title: 'a', body: 'x'),
      Reminder(at: at, title: 'b', body: 'y'),
    ]);

    expect(calls.map((c) => c.method), [
      'cancelAllPendingNotifications',
      'zonedSchedule',
      'zonedSchedule',
    ]);
    final first = calls[1].arguments as Map;
    final second = calls[2].arguments as Map;
    expect(first['title'], 'a');
    expect(first['timeZoneName'], 'Asia/Tokyo');
    expect(first['scheduledDateTime'], '2100-01-01T20:00:00');
    expect(first['id'], isNot(second['id']));
  });
}
