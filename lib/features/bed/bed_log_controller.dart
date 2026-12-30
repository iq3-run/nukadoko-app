import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukadoko/core/persisted_notifier.dart';
import 'package:nukadoko/features/bed/bed_event.dart';

final bedLogProvider = AsyncNotifierProvider<BedLogController, List<BedEvent>>(
  BedLogController.new,
);

/// Everything done to the nuka bed, newest first.
class BedLogController extends PersistedNotifier<List<BedEvent>> {
  @override
  String get storageKey => 'bed_log_v1';

  @override
  List<BedEvent> get initialValue => const [];

  @override
  List<BedEvent> decode(Object? json) => [
    for (final e in decodeObjectList(json)) BedEvent.fromJson(e),
  ];

  @override
  Object? encode(List<BedEvent> value) => [for (final e in value) e.toJson()];

  Future<void> add(BedEvent event) => mutate(
    (events) => [...events, event]..sort((a, b) => b.at.compareTo(a.at)),
  );

  Future<void> remove(int id) => mutate(
    (events) => [
      for (final e in events)
        if (e.id != id) e,
    ],
  );
}
