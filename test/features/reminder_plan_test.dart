import 'package:flutter_test/flutter_test.dart';
import 'package:nukadoko/features/bed/bed_event.dart';
import 'package:nukadoko/features/notifications/reminder_plan.dart';
import 'package:nukadoko/features/pickles/pickle.dart';
import 'package:nukadoko/features/settings/settings.dart';

final _now = DateTime(2026, 7, 10, 12);

BedEvent _event(CareType type, DateTime at) =>
    BedEvent(id: at.millisecondsSinceEpoch, type: type, at: at);

Pickle _pickle(int id, {int hours = 6, DateTime? finishedAt}) => Pickle(
  id: id,
  name: 'きゅうり',
  emoji: '🥒',
  startedAt: _now,
  targetHours: hours,
  limitHours: hours * 2,
  finishedAt: finishedAt,
);

List<Reminder> _plan({
  List<BedEvent> events = const [],
  List<Pickle> pickles = const [],
  Settings settings = const Settings(),
  DateTime? now,
}) => _planWithLate(
  events: events,
  pickles: pickles,
  settings: settings,
  now: now,
).where((r) => r.at.isAfter(now ?? _now)).toList();

List<Reminder> _planWithLate({
  List<BedEvent> events = const [],
  List<Pickle> pickles = const [],
  Settings settings = const Settings(),
  DateTime? now,
}) => planReminders(
  events: events,
  pickles: pickles,
  settings: settings,
  now: now ?? _now,
);

void main() {
  test('stirring repeats daily from the due day at the chosen time', () {
    final plan = _plan(events: [_event(CareType.stir, _now)]);
    expect(plan.first.at, DateTime(2026, 7, 11, 20));
    expect(plan[1].at, DateTime(2026, 7, 12, 20));
    expect(plan.first.body, '混ぜる');
  });

  test('when overdue, starts today unless the time has already passed', () {
    final events = [_event(CareType.stir, DateTime(2026, 7))];
    expect(_plan(events: events).first.at, DateTime(2026, 7, 10, 20));
    expect(
      _plan(events: events, now: DateTime(2026, 7, 10, 20)).first.at,
      DateTime(2026, 7, 11, 20),
    );
  });

  test('cares due on the same day share one notification', () {
    final settings = const Settings()
        .withInterval(CareType.nuka, 2)
        .withInterval(CareType.salt, 2);
    final plan = _plan(
      settings: settings,
      events: [_event(CareType.nuka, _now), _event(CareType.salt, _now)],
    );
    expect(plan[0].body, '混ぜる');
    expect(plan[1].at, DateTime(2026, 7, 12, 20));
    expect(plan[1].body, '混ぜる・ぬかを足す・塩を足す');
  });

  test('without stir reminders, others notify on their due day only', () {
    final plan = _plan(
      settings: const Settings().withInterval(CareType.stir, 0),
      events: [_event(CareType.nuka, _now)],
    );
    expect(plan.single.at, DateTime(2026, 7, 24, 20));
  });

  test('only pickles still in the bed and not yet ready notify', () {
    final plan = _plan(
      pickles: [
        _pickle(1),
        _pickle(2, finishedAt: _now),
        _pickle(3, hours: 0),
      ],
    );
    expect(plan.single.at, _now.add(const Duration(hours: 6)));
    expect(plan.single.title, contains('きゅうり'));
  });

  test('is sorted and stays below the iOS limit, dropping the latest', () {
    final plan = _plan(
      events: [_event(CareType.stir, _now)],
      pickles: [for (var i = 1; i <= 80; i++) _pickle(i, hours: i)],
    );
    expect(plan, hasLength(maxReminders));
    for (var i = 1; i < plan.length; i++) {
      expect(plan[i].at.isBefore(plan[i - 1].at), isFalse);
    }
    expect(plan.first.at, _now.add(const Duration(hours: 1)));
  });

  test('keeps what may still be delivered late, until it is dealt with', () {
    final now = _now.add(const Duration(hours: 7));
    final late = _planWithLate(pickles: [_pickle(1)], now: now);
    expect(late.single.at, _now.add(const Duration(hours: 6)));
    expect(late.single.key, _plan(pickles: [_pickle(1)]).single.key);

    expect(
      _planWithLate(
        pickles: [_pickle(1, finishedAt: now)],
        now: now,
      ),
      isEmpty,
    );
    expect(
      _planWithLate(
        pickles: [_pickle(1)],
        now: _now.add(const Duration(days: 2)),
      ),
      isEmpty,
    );
  });

  test('nothing is planned when notifications are off', () {
    final plan = _plan(
      settings: const Settings(notificationsEnabled: false),
      events: [_event(CareType.stir, _now)],
      pickles: [_pickle(1)],
    );
    expect(plan, isEmpty);
  });
}
