import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferencesAsync>(
  (ref) => SharedPreferencesAsync(),
);

/// Base for notifiers whose whole state is one JSON value in
/// `SharedPreferences`.
///
/// Mutations run one at a time, and only publish a new state after it has
/// been written. If the stored value can't be read, mutations fail too:
/// writing on top of an empty value would destroy the user's records.
abstract class PersistedNotifier<T> extends AsyncNotifier<T> {
  Future<void> _queue = Future.value();

  @protected
  String get storageKey;

  @protected
  T get initialValue;

  @protected
  T decode(Object? json);

  @protected
  Object? encode(T value);

  @override
  Future<T> build() async {
    final raw = await ref
        .watch(sharedPreferencesProvider)
        .getString(storageKey);
    return raw == null ? initialValue : decode(jsonDecode(raw));
  }

  /// Completes with an error when loading or writing failed; `state` then
  /// still holds the last good value.
  @protected
  Future<void> mutate(T Function(T current) update) {
    final result = _queue.then((_) async {
      final updated = update(await future);
      await ref
          .read(sharedPreferencesProvider)
          .setString(storageKey, jsonEncode(encode(updated)));
      if (ref.mounted) state = AsyncData(updated);
    });
    // The caller gets the error; the queue itself must survive it.
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }
}

/// Dates are stored as epoch milliseconds so they stay the same instant when
/// the device's time zone changes.
int encodeInstant(DateTime t) => t.millisecondsSinceEpoch;

DateTime decodeInstant(Object? json) =>
    DateTime.fromMillisecondsSinceEpoch(json! as int);

List<Map<String, dynamic>> decodeObjectList(Object? json) =>
    (json! as List).cast<Map<String, dynamic>>();
