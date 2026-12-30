import 'package:flutter/foundation.dart';
import 'package:nukadoko/features/bed/bed_event.dart';

/// Where the bed is kept. Fermentation slows down in the fridge, so this
/// drives both the pickling times and how often to stir. Names are persisted.
enum BedLocation {
  room('常温', stirIntervalDays: 1),
  fridge('冷蔵庫', stirIntervalDays: 3);

  new(this.label, {required this.stirIntervalDays});

  final String label;
  final int stirIntervalDays;
}

const maxIntervalDays = 90;

@immutable
class Settings {
  const new({
    this.location = BedLocation.room,
    this.intervals = const {
      CareType.stir: 1,
      CareType.nuka: 14,
      CareType.salt: 14,
      CareType.spice: 30,
    },
    this.notificationsEnabled = true,
    this.reminderHour = 20,
    this.reminderMinute = 0,
  });

  factory fromJson(Map<String, dynamic> json) {
    const defaults = Settings();
    final intervals = json['intervals'] as Map<String, dynamic>;
    return Settings(
      location: BedLocation.values.byName(json['location'] as String),
      intervals: {
        for (final type in CareType.values)
          type: intervals[type.name] as int? ?? defaults.intervalDays(type),
      },
      notificationsEnabled: json['notificationsEnabled'] as bool,
      reminderHour: json['reminderHour'] as int,
      reminderMinute: json['reminderMinute'] as int,
    );
  }

  final BedLocation location;

  /// Days between two cares of the same type; 0 turns its reminder off.
  final Map<CareType, int> intervals;
  final bool notificationsEnabled;
  final int reminderHour;
  final int reminderMinute;

  int intervalDays(CareType type) => intervals[type] ?? 0;

  /// Also resets the stir interval to what suits [location].
  Settings withLocation(BedLocation location) => copyWith(
    location: location,
    intervals: {...intervals, CareType.stir: location.stirIntervalDays},
  );

  Settings withInterval(CareType type, int days) =>
      copyWith(intervals: {...intervals, type: days.clamp(0, maxIntervalDays)});

  Settings copyWith({
    BedLocation? location,
    Map<CareType, int>? intervals,
    bool? notificationsEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) => Settings(
    location: location ?? this.location,
    intervals: intervals ?? this.intervals,
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    reminderHour: reminderHour ?? this.reminderHour,
    reminderMinute: reminderMinute ?? this.reminderMinute,
  );

  Map<String, dynamic> toJson() => {
    'location': location.name,
    'intervals': {
      for (final MapEntry(:key, :value) in intervals.entries) key.name: value,
    },
    'notificationsEnabled': notificationsEnabled,
    'reminderHour': reminderHour,
    'reminderMinute': reminderMinute,
  };
}
