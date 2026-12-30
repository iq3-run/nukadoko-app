import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Source of the current time, overridable in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The current time for display, refreshed often enough for a UI that shows
/// minutes at most, and immediately when the app returns to the foreground.
final nowProvider = NotifierProvider<NowController, DateTime>(
  NowController.new,
);

class NowController extends Notifier<DateTime> {
  @override
  DateTime build() {
    final clock = ref.watch(clockProvider);
    final timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => state = clock(),
    );
    final lifecycle = AppLifecycleListener(onResume: () => state = clock());
    ref
      ..onDispose(timer.cancel)
      ..onDispose(lifecycle.dispose);
    return clock();
  }
}

/// Calendar days from [from] to [to]; 23:59 to 00:01 the next day counts as 1.
/// Goes through UTC so a daylight-saving change can't make a day 23 hours.
int calendarDaysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
