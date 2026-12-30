import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukadoko/core/clock.dart';
import 'package:nukadoko/features/bed/bed_event.dart';
import 'package:nukadoko/features/bed/bed_log_controller.dart';
import 'package:nukadoko/features/notifications/notification_service.dart';
import 'package:nukadoko/features/notifications/reminder_plan.dart';
import 'package:nukadoko/features/pickles/pickle.dart';
import 'package:nukadoko/features/pickles/pickles_controller.dart';
import 'package:nukadoko/features/settings/settings.dart';
import 'package:nukadoko/features/settings/settings_controller.dart';

typedef _Sources = ({
  List<BedEvent> events,
  List<Pickle> pickles,
  Settings settings,
});

/// Null until everything is loaded: planning from a partial state would
/// cancel notifications that are still wanted.
final _sourcesProvider = Provider<_Sources?>((ref) {
  final events = ref.watch(bedLogProvider).value;
  final pickles = ref.watch(picklesProvider).value;
  final settings = ref.watch(settingsProvider).value;
  if (events == null || pickles == null || settings == null) return null;
  return (events: events, pickles: pickles, settings: settings);
});

final notificationAccessProvider = FutureProvider<NotificationAccess>(
  (ref) => ref.watch(notificationServiceProvider).access(),
);

/// Mounted once at the app root; keeps the device's pending notifications in
/// step with the records. Failures are logged only: the rest of the app works
/// without notifications.
class NotificationScheduler extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<NotificationScheduler> createState() =>
      _NotificationSchedulerState();
}

class _NotificationSchedulerState extends ConsumerState<NotificationScheduler> {
  late final AppLifecycleListener _lifecycle;
  bool _initialized = false;
  bool _running = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    // Extends the planning horizon and picks up a changed time zone.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.invalidate(notificationAccessProvider);
        _requestSync();
      },
    );
    unawaited(_bootstrap());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final service = ref.read(notificationServiceProvider);
    try {
      await service.init();
      _initialized = true;
      // Before the permission dialog, which can stay open indefinitely.
      _requestSync();
      await service.requestPermissions();
      if (mounted) ref.invalidate(notificationAccessProvider);
    } on Object catch (e) {
      debugPrint('NotificationScheduler: failed to initialize: $e');
    }
  }

  void _requestSync() {
    _dirty = true;
    if (!_running) unawaited(_sync());
  }

  /// One pass at a time; a request during a pass triggers another one, so
  /// the last pass always sees the latest records.
  Future<void> _sync() async {
    _running = true;
    try {
      while (_dirty && _initialized && mounted) {
        _dirty = false;
        final sources = ref.read(_sourcesProvider);
        if (sources == null) return;
        final now = ref.read(clockProvider)();
        await ref
            .read(notificationServiceProvider)
            .replaceAll(
              planReminders(
                events: sources.events,
                pickles: sources.pickles,
                settings: sources.settings,
                now: now,
              ),
              now,
            );
      }
    } on Object catch (e) {
      debugPrint('NotificationScheduler: failed to schedule: $e');
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(_sourcesProvider, (_, _) => _requestSync());
    return widget.child;
  }
}
