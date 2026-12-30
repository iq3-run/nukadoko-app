import 'package:flutter/foundation.dart';
import 'package:nukadoko/features/settings/settings.dart';

typedef HourRange = ({int min, int max});

@immutable
class Food {
  const new({
    required this.name,
    required this.emoji,
    required this.months,
    required this.room,
    required this.fridge,
    required this.prep,
  });

  final String name;
  final String emoji;

  /// Months in season; empty for foods without a season.
  final Set<int> months;

  /// Pickling time at roughly 20–25°C.
  final HourRange room;
  final HourRange fridge;
  final String prep;

  bool inSeason(int month) => months.contains(month);

  HourRange hoursFor(BedLocation location) => switch (location) {
    BedLocation.room => room,
    BedLocation.fridge => fridge,
  };
}

/// [foods] with those in season for [month] first, otherwise in order.
List<Food> foodsBySeason(List<Food> foods, int month) => [
  ...foods.where((f) => f.inSeason(month)),
  ...foods.where((f) => !f.inSeason(month)),
];
