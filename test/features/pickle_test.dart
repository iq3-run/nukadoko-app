import 'package:flutter_test/flutter_test.dart';
import 'package:nukadoko/features/guide/food.dart';
import 'package:nukadoko/features/guide/foods.dart';
import 'package:nukadoko/features/pickles/pickle.dart';
import 'package:nukadoko/features/settings/settings.dart';

void main() {
  test('stage and progress follow the pickling time', () {
    final pickle = Pickle(
      id: 1,
      name: 'きゅうり',
      emoji: '🥒',
      startedAt: DateTime(2026, 7, 1, 8),
      targetHours: 6,
      limitHours: 12,
    );
    expect(pickle.stageAt(DateTime(2026, 7, 1, 13, 59)), PickleStage.pickling);
    expect(pickle.stageAt(DateTime(2026, 7, 1, 14)), PickleStage.ready);
    expect(pickle.stageAt(DateTime(2026, 7, 1, 20)), PickleStage.ready);
    expect(pickle.stageAt(DateTime(2026, 7, 1, 20, 1)), PickleStage.over);
    expect(pickle.progressAt(DateTime(2026, 7, 1, 11)), 0.5);
    expect(pickle.progressAt(DateTime(2026, 7, 1, 7)), 0);
    expect(pickle.progressAt(DateTime(2026, 7, 9)), 1);
  });

  test('the stepper is reversible across its step sizes and bounded', () {
    for (final (from, to) in [(23, 24), (24, 30), (66, 72), (72, 96)]) {
      expect(stepPickleHours(from, up: true), to);
      expect(stepPickleHours(to, up: false), from);
    }
    expect(stepPickleHours(minPickleHours, up: false), minPickleHours);
    expect(stepPickleHours(maxPickleHours, up: true), maxPickleHours);
  });

  test('guide data is consistent', () {
    expect(foods.map((f) => f.name).toSet(), hasLength(foods.length));
    for (final food in foods) {
      // Newer emoji are missing from the fonts of older Android versions.
      expect(food.emoji.runes.every((r) => r < 0x1FA70), isTrue);
      expect(food.months.every((m) => m >= 1 && m <= 12), isTrue);
      for (final location in BedLocation.values) {
        final hours = food.hoursFor(location);
        expect(hours.min, lessThan(hours.max), reason: food.name);
      }
      expect(food.fridge.min, greaterThan(food.room.min), reason: food.name);
    }
    for (var month = 1; month <= 12; month++) {
      expect(foods.any((f) => f.inSeason(month)), isTrue, reason: '$month月');
      expect(foodsBySeason(foods, month), unorderedEquals(foods));
      expect(foodsBySeason(foods, month).first.inSeason(month), isTrue);
    }
  });
}
