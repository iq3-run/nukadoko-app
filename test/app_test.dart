import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nukadoko/app.dart';
import 'package:nukadoko/features/notifications/notification_service.dart';

import 'fakes.dart';

void main() {
  late DateTime now;
  late FakeNotificationService notifications;

  setUp(() {
    now = DateTime(2026, 7, 10, 12);
    notifications = FakeNotificationService();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: testOverrides(
          clock: () => now,
          notifications: notifications,
        ),
        child: const NukadokoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('recording a stir schedules the next one; undo clears it', (
    tester,
  ) async {
    installPreferences();
    await pumpApp(tester);
    expect(find.text('まだ記録がありません。'), findsOneWidget);
    expect(notifications.pending, isEmpty);

    await tester.tap(find.text('今、混ぜた'));
    await tester.pumpAndSettle();
    expect(find.text('今日'), findsOneWidget);
    expect(notifications.pending.first.at, DateTime(2026, 7, 11, 20));

    await tester.tap(find.text('元に戻す'));
    await tester.pumpAndSettle();
    expect(find.text('まだ記録がありません。'), findsOneWidget);
    expect(notifications.pending, isEmpty);
  });

  testWidgets('adding nuka records the amount', (tester) async {
    installPreferences();
    await pumpApp(tester);
    await tester.tap(find.text('足した').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '150');
    await tester.tap(find.text('記録する'));
    await tester.pumpAndSettle();

    expect(find.text('ぬか 150g'), findsOneWidget);
  });

  testWidgets('pickles from the guide become ready and can be taken out', (
    tester,
  ) async {
    installPreferences();
    await pumpApp(tester);
    await tester.tap(find.text('食材ガイド'));
    await tester.pumpAndSettle();
    expect(find.text('7月が旬'), findsOneWidget);
    await tester.tap(find.text('きゅうり'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('これを漬ける'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('漬け始める'));
    await tester.pumpAndSettle();

    expect(find.text('あと6時間'), findsOneWidget);
    expect(notifications.pending.single.at, DateTime(2026, 7, 10, 18));

    now = DateTime(2026, 7, 10, 18);
    await tester.pump(const Duration(seconds: 31));
    expect(find.text('食べごろです'), findsOneWidget);

    await tester.pumpAndSettle();
    await tester.tap(find.text('取り出した'));
    await tester.pumpAndSettle();
    expect(find.text('取り出したもの'), findsOneWidget);
    expect(find.text('7/10(金)・6時間漬けた'), findsOneWidget);
  });

  testWidgets('a custom food needs a name', (tester) async {
    installPreferences();
    await pumpApp(tester);
    await tester.tap(find.text('漬け込み'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('漬ける'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_drop_down));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('その他（'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.textContaining('その他（'));
    await tester.pumpAndSettle();

    final start = find.widgetWithText(FilledButton, '漬け始める');
    expect(tester.widget<FilledButton>(start).onPressed, isNull);
    await tester.enterText(find.byType(TextField).last, 'アボカド');
    await tester.pump();
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.text('アボカド'), findsOneWidget);
    expect(find.text('あと12時間'), findsOneWidget);
  });

  testWidgets('switching to the fridge changes times and stir interval', (
    tester,
  ) async {
    installPreferences();
    await pumpApp(tester);
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('冷蔵庫'));
    await tester.pumpAndSettle();
    expect(find.text('3日'), findsOneWidget);

    await tester.tapAt(const Offset(200, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('食材ガイド'));
    await tester.pumpAndSettle();
    expect(find.text('冷蔵庫 18〜24時間'), findsWidgets);
  });

  testWidgets('holding + keeps adding hours until released', (tester) async {
    installPreferences();
    await pumpApp(tester);
    await tester.tap(find.text('漬け込み'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('漬ける'));
    await tester.pumpAndSettle();
    expect(find.text('6時間'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add).last);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('7時間'), findsOneWidget);

    final hold = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.add).last),
    );
    await tester.pump(const Duration(milliseconds: 510));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await hold.up();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('12時間'), findsOneWidget);
  });

  testWidgets('holding - stops at the minimum', (tester) async {
    installPreferences();
    await pumpApp(tester);
    await tester.tap(find.text('漬け込み'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('漬ける'));
    await tester.pumpAndSettle();
    final hold = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.remove)),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 510));
    }
    await hold.up();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1時間'), findsOneWidget);
  });

  testWidgets('offers exact alarms when notifications would be late', (
    tester,
  ) async {
    installPreferences();
    notifications.currentAccess = NotificationAccess.delayed;
    await pumpApp(tester);
    await tester.tap(find.text('許可する'));
    await tester.pumpAndSettle();
    expect(notifications.exactAlarmRequests, 1);

    notifications.currentAccess = NotificationAccess.full;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('許可する'), findsNothing);
  });

  testWidgets('a failed save is reported and nothing changes', (tester) async {
    installPreferences().failWrites = true;
    await pumpApp(tester);
    await tester.tap(find.text('今、混ぜた'));
    await tester.pumpAndSettle();
    expect(find.text('保存できませんでした'), findsOneWidget);
    expect(find.text('まだ記録がありません。'), findsOneWidget);
  });

  testWidgets('unreadable records are reported', (tester) async {
    installPreferences({'bed_log_v1': 'broken'});
    await pumpApp(tester);
    expect(find.textContaining('記録を読み込めませんでした'), findsOneWidget);
  });
}
