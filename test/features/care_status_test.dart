import 'package:flutter_test/flutter_test.dart';
import 'package:nukadoko/features/bed/bed_event.dart';
import 'package:nukadoko/features/bed/care_status.dart';
import 'package:nukadoko/features/settings/settings.dart';

BedEvent _event(CareType type, DateTime at) =>
    BedEvent(id: at.millisecondsSinceEpoch, type: type, at: at);

void main() {
  const settings = Settings();

  test('nothing recorded means nothing is due', () {
    final status = CareStatus.of(
      CareType.stir,
      const [],
      settings,
      DateTime(2026, 7),
    );
    expect(status.elapsedDays, isNull);
    expect(status.isDue, isFalse);
  });

  test('becomes due by calendar day, then overdue', () {
    final events = [_event(CareType.stir, DateTime(2026, 7, 1, 23))];
    CareStatus at(DateTime now) =>
        CareStatus.of(CareType.stir, events, settings, now);

    expect(at(DateTime(2026, 7, 1, 23, 30)).daysUntilDue, 1);
    expect(at(DateTime(2026, 7, 2, 0, 5)).daysUntilDue, 0);
    expect(at(DateTime(2026, 7, 2, 0, 5)).isDue, isTrue);
    expect(at(DateTime(2026, 7, 4)).daysUntilDue, -2);
  });

  test('adding something counts as stirring, not the other way round', () {
    final events = [
      _event(CareType.salt, DateTime(2026, 7, 3)),
      _event(CareType.stir, DateTime(2026, 7, 4)),
      _event(CareType.nuka, DateTime(2026, 7, 5)),
    ];
    expect(lastCareAt(CareType.stir, events), DateTime(2026, 7, 5));
    expect(lastCareAt(CareType.salt, events), DateTime(2026, 7, 3));
  });

  test('an interval of zero turns the reminder off', () {
    final off = settings.withInterval(CareType.stir, 0);
    final events = [_event(CareType.stir, DateTime(2026))];
    expect(careDueDay(CareType.stir, events, off), isNull);
  });
}
