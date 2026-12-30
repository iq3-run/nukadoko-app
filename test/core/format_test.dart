import 'package:flutter_test/flutter_test.dart';
import 'package:nukadoko/core/clock.dart';
import 'package:nukadoko/core/format.dart';

void main() {
  test('formatDuration picks the unit by size', () {
    expect(formatDuration(const Duration(minutes: -5)), '0分');
    expect(formatDuration(const Duration(minutes: 59)), '59分');
    expect(formatDuration(const Duration(minutes: 60)), '1時間');
    expect(formatDuration(const Duration(hours: 24)), '1日');
    expect(formatDuration(const Duration(hours: 54)), '2日6時間');
  });

  test('formatRemaining rounds up', () {
    expect(formatRemaining(const Duration(seconds: 1)), '1分');
    expect(formatRemaining(const Duration(minutes: 59, seconds: 1)), '1時間');
    expect(formatRemaining(const Duration(hours: 6, minutes: 59)), '7時間');
    expect(formatRemaining(const Duration(hours: 6)), '6時間');
  });

  test('formatDateTime includes the weekday', () {
    expect(formatDateTime(DateTime(2026, 7, 5, 9, 3)), '7/5(日) 9:03');
  });

  test('calendarDaysBetween counts midnights, not 24-hour spans', () {
    expect(
      calendarDaysBetween(DateTime(2026, 7, 1, 23, 59), DateTime(2026, 7, 2)),
      1,
    );
    expect(
      calendarDaysBetween(DateTime(2026, 7), DateTime(2026, 7, 1, 23, 59)),
      0,
    );
  });
}
