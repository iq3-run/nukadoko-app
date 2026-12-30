import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukadoko/core/persisted_notifier.dart';
import 'package:nukadoko/features/pickles/pickle.dart';

final picklesProvider = AsyncNotifierProvider<PicklesController, List<Pickle>>(
  PicklesController.new,
);

/// Everything pickled so far, including what has been taken out.
class PicklesController extends PersistedNotifier<List<Pickle>> {
  @override
  String get storageKey => 'pickles_v1';

  @override
  List<Pickle> get initialValue => const [];

  @override
  List<Pickle> decode(Object? json) => [
    for (final e in decodeObjectList(json)) Pickle.fromJson(e),
  ];

  @override
  Object? encode(List<Pickle> value) => [for (final p in value) p.toJson()];

  Future<void> add(Pickle pickle) => mutate((all) => [...all, pickle]);

  /// Pass null to put it back in the bed.
  Future<void> setFinished(int id, DateTime? at) => mutate(
    (all) => [
      for (final p in all)
        if (p.id == id) p.withFinishedAt(at) else p,
    ],
  );

  Future<void> remove(int id) => mutate(
    (all) => [
      for (final p in all)
        if (p.id != id) p,
    ],
  );
}
