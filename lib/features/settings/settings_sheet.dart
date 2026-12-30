import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nukadoko/core/format.dart';
import 'package:nukadoko/core/ui.dart';
import 'package:nukadoko/features/bed/bed_event.dart';
import 'package:nukadoko/features/settings/settings.dart';
import 'package:nukadoko/features/settings/settings_controller.dart';

class SettingsSheet extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> change(Settings Function(Settings) update) => saveWithFeedback(
      ScaffoldMessenger.of(context),
      () => ref.read(settingsProvider.notifier).change(update),
    );

    return AsyncBody(
      value: ref.watch(settingsProvider),
      builder: (settings) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('設定', style: Theme.of(context).textTheme.titleLarge),
          const SectionTitle('ぬか床の置き場所'),
          SegmentedButton<BedLocation>(
            segments: [
              for (final l in BedLocation.values)
                ButtonSegment(value: l, label: Text(l.label)),
            ],
            selected: {settings.location},
            onSelectionChanged: (selected) =>
                change((s) => s.withLocation(selected.single)),
          ),
          const SizedBox(height: 4),
          Text(
            '漬け時間の目安と、かき混ぜの間隔が切り替わります。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SectionTitle('お手入れの間隔'),
          for (final type in CareType.values)
            _IntervalRow(
              type: type,
              days: settings.intervalDays(type),
              onStep: (step) => change(
                (s) => s.withInterval(type, s.intervalDays(type) + step),
              ),
            ),
          const SectionTitle('通知'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('お手入れと食べごろを知らせる'),
            value: settings.notificationsEnabled,
            onChanged: (on) =>
                change((s) => s.copyWith(notificationsEnabled: on)),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: settings.notificationsEnabled,
            title: const Text('お手入れを知らせる時刻'),
            trailing: Text(
              formatTime(settings.reminderHour, settings.reminderMinute),
            ),
            onTap: () async {
              final time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(
                  hour: settings.reminderHour,
                  minute: settings.reminderMinute,
                ),
              );
              if (time == null || !context.mounted) return;
              await change(
                (s) => s.copyWith(
                  reminderHour: time.hour,
                  reminderMinute: time.minute,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _IntervalRow extends StatelessWidget {
  const new({required this.type, required this.days, required this.onStep});

  final CareType type;
  final int days;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text('${type.emoji} ${type.label}')),
      IconButton(
        tooltip: '${type.label}の間隔を短くする',
        icon: const Icon(Icons.remove),
        onPressed: days <= 0 ? null : () => onStep(-1),
      ),
      SizedBox(
        width: 64,
        child: Text(days == 0 ? 'なし' : '$days日', textAlign: TextAlign.center),
      ),
      IconButton(
        tooltip: '${type.label}の間隔を長くする',
        icon: const Icon(Icons.add),
        onPressed: days >= maxIntervalDays ? null : () => onStep(1),
      ),
    ],
  );
}
