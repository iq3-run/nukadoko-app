import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukadoko/core/persisted_notifier.dart';
import 'package:nukadoko/features/settings/settings.dart';

final settingsProvider = AsyncNotifierProvider<SettingsController, Settings>(
  SettingsController.new,
);

class SettingsController extends PersistedNotifier<Settings> {
  @override
  String get storageKey => 'settings_v1';

  @override
  Settings get initialValue => const Settings();

  @override
  Settings decode(Object? json) =>
      Settings.fromJson(json! as Map<String, dynamic>);

  @override
  Object? encode(Settings value) => value.toJson();

  Future<void> change(Settings Function(Settings) update) => mutate(update);
}
