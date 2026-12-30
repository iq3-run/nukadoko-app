import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nukadoko/features/bed/bed_event.dart';
import 'package:nukadoko/features/bed/bed_log_controller.dart';
import 'package:nukadoko/features/pickles/pickle.dart';
import 'package:nukadoko/features/pickles/pickles_controller.dart';
import 'package:nukadoko/features/settings/settings.dart';
import 'package:nukadoko/features/settings/settings_controller.dart';
import 'package:shared_preferences_platform_interface/types.dart';

import '../fakes.dart';

BedEvent _event(int id) =>
    BedEvent(id: id, type: CareType.stir, at: DateTime(2026, 7, id));

ProviderContainer _container() => ProviderContainer.test(retry: (_, _) => null);

void main() {
  test('everything survives a restart', () async {
    installPreferences();
    final before = _container();
    await before
        .read(bedLogProvider.notifier)
        .add(
          BedEvent(
            id: 1,
            type: CareType.spice,
            at: DateTime(2026, 7, 1, 8),
            grams: 20,
            memo: '昆布',
          ),
        );
    await before
        .read(picklesProvider.notifier)
        .add(
          Pickle(
            id: 1,
            name: 'なす',
            emoji: '🍆',
            startedAt: DateTime(2026, 7, 1, 8),
            targetHours: 10,
            limitHours: 16,
            finishedAt: DateTime(2026, 7, 1, 20),
          ),
        );
    await before
        .read(settingsProvider.notifier)
        .change(
          (s) => s
              .withLocation(BedLocation.fridge)
              .copyWith(reminderHour: 7, notificationsEnabled: false),
        );

    final after = _container();
    final event = (await after.read(bedLogProvider.future)).single;
    expect(event.toJson(), {
      'id': 1,
      'type': 'spice',
      'at': DateTime(2026, 7, 1, 8).millisecondsSinceEpoch,
      'grams': 20,
      'memo': '昆布',
    });
    final pickle = (await after.read(picklesProvider.future)).single;
    expect(pickle.name, 'なす');
    expect(pickle.finishedAt, DateTime(2026, 7, 1, 20));
    final settings = await after.read(settingsProvider.future);
    expect(settings.location, BedLocation.fridge);
    expect(settings.intervalDays(CareType.stir), 3);
    expect(settings.reminderHour, 7);
    expect(settings.notificationsEnabled, isFalse);
  });

  test('concurrent changes are all kept, newest first', () async {
    installPreferences();
    final container = _container();
    final log = container.read(bedLogProvider.notifier);
    await Future.wait([log.add(_event(1)), log.add(_event(3))]);
    await Future.wait([log.add(_event(2)), log.remove(3)]);

    final events = await container.read(bedLogProvider.future);
    expect(events.map((e) => e.id), [2, 1]);
  });

  test(
    'a failed write keeps the last good value and later ones work',
    () async {
      final preferences = installPreferences();
      final container = _container();
      final log = container.read(bedLogProvider.notifier);
      await log.add(_event(1));

      preferences.failWrites = true;
      await expectLater(log.add(_event(2)), throwsException);
      expect(container.read(bedLogProvider).value!.map((e) => e.id), [1]);

      preferences.failWrites = false;
      await log.add(_event(3));
      expect(container.read(bedLogProvider).value!.map((e) => e.id), [3, 1]);
    },
  );

  test('unreadable data is never overwritten', () async {
    final preferences = installPreferences({'bed_log_v1': 'broken'});
    final container = _container();

    await expectLater(
      container.read(bedLogProvider.notifier).add(_event(1)),
      throwsFormatException,
    );
    expect(
      await preferences.getString(
        'bed_log_v1',
        const SharedPreferencesOptions(),
      ),
      'broken',
    );
  });
}
