import 'package:flutter/foundation.dart';
import 'package:nukadoko/core/clock.dart';
import 'package:nukadoko/features/bed/bed_event.dart';
import 'package:nukadoko/features/settings/settings.dart';

/// When [type] was last done. Adding anything means mixing it in, so every
/// event counts as a stir as well.
DateTime? lastCareAt(CareType type, List<BedEvent> events) {
  DateTime? last;
  for (final event in events) {
    if (type != CareType.stir && event.type != type) continue;
    if (last == null || event.at.isAfter(last)) last = event.at;
  }
  return last;
}

/// The day (at midnight) on which [type] should be done next. Null when it
/// has never been recorded or its reminder is off.
DateTime? careDueDay(CareType type, List<BedEvent> events, Settings settings) {
  final interval = settings.intervalDays(type);
  final last = lastCareAt(type, events);
  if (interval == 0 || last == null) return null;
  return DateTime(last.year, last.month, last.day + interval);
}

@immutable
class CareStatus {
  const new({
    required this.type,
    required this.lastAt,
    required this.elapsedDays,
    required this.daysUntilDue,
  });

  factory of(
    CareType type,
    List<BedEvent> events,
    Settings settings,
    DateTime now,
  ) {
    final lastAt = lastCareAt(type, events);
    final due = careDueDay(type, events, settings);
    return CareStatus(
      type: type,
      lastAt: lastAt,
      elapsedDays: lastAt == null ? null : calendarDaysBetween(lastAt, now),
      daysUntilDue: due == null ? null : calendarDaysBetween(now, due),
    );
  }

  final CareType type;
  final DateTime? lastAt;
  final int? elapsedDays;

  /// Zero when due today, negative when overdue.
  final int? daysUntilDue;

  bool get isDue => (daysUntilDue ?? 1) <= 0;
}
