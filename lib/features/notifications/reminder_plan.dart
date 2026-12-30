import 'package:flutter/foundation.dart';
import 'package:nukadoko/core/clock.dart';
import 'package:nukadoko/features/bed/bed_event.dart';
import 'package:nukadoko/features/bed/care_status.dart';
import 'package:nukadoko/features/pickles/pickle.dart';
import 'package:nukadoko/features/settings/settings.dart';

/// iOS silently drops pending notifications beyond 64.
const maxReminders = 60;

/// Reminders are only registered this far ahead; every app launch extends
/// them.
const _horizonDays = 30;

@immutable
class Reminder {
  const new({
    required this.key,
    required this.at,
    required this.title,
    required this.body,
  });

  /// Identifies the same reminder across plans.
  final String key;

  final DateTime at;
  final String title;
  final String body;
}

/// All notifications wanted, given that nothing else gets recorded from now
/// on. Any new record replaces the whole plan.
///
/// Includes those of the last day that are still relevant: Android can
/// deliver late, and such a notification must not be cancelled meanwhile.
///
/// Bed care is merged into at most one notification a day. Stirring is what
/// keeps a bed alive, so it repeats daily until recorded; the others notify
/// on their due day only and afterwards just appear next to a stir reminder.
List<Reminder> planReminders({
  required List<BedEvent> events,
  required List<Pickle> pickles,
  required Settings settings,
  required DateTime now,
}) {
  if (!settings.notificationsEnabled) return const [];

  final lateLimit = now.subtract(const Duration(days: 1));
  final dueDays = {
    for (final type in CareType.values)
      type: ?careDueDay(type, events, settings),
  };
  final reminders = <Reminder>[
    for (final pickle in pickles)
      if (pickle.finishedAt == null && pickle.readyAt.isAfter(lateLimit))
        Reminder(
          key: 'pickle-${pickle.id}-${pickle.readyAt.millisecondsSinceEpoch}',
          at: pickle.readyAt,
          title: '${pickle.emoji} ${pickle.name}が食べごろです',
          body: '漬け始めてから目安の時間になりました。',
        ),
  ];

  for (var offset = 0; offset <= _horizonDays; offset++) {
    final at = DateTime(
      now.year,
      now.month,
      now.day + offset,
      settings.reminderHour,
      settings.reminderMinute,
    );
    final due = [
      for (final MapEntry(key: type, value: day) in dueDays.entries)
        if (!day.isAfter(at)) type,
    ];
    final notifies = due.any(
      (type) =>
          type == CareType.stir || calendarDaysBetween(dueDays[type]!, at) == 0,
    );
    if (!notifies) continue;
    reminders.add(
      Reminder(
        key: 'care-${at.millisecondsSinceEpoch}',
        at: at,
        title: 'ぬか床のお手入れの時間です',
        body: due.map((type) => type.action).join('・'),
      ),
    );
  }

  reminders.sort((a, b) => a.at.compareTo(b.at));
  return reminders.take(maxReminders).toList();
}
