import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nukadoko/core/clock.dart';
import 'package:nukadoko/core/format.dart';
import 'package:nukadoko/core/ui.dart';
import 'package:nukadoko/features/bed/bed_event.dart';
import 'package:nukadoko/features/bed/bed_log_controller.dart';
import 'package:nukadoko/features/bed/care_status.dart';
import 'package:nukadoko/features/bed/record_care_sheet.dart';
import 'package:nukadoko/features/settings/settings_controller.dart';

const _historyLimit = 50;

class BedScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    return AsyncBody(
      value: ref.watch(settingsProvider),
      builder: (settings) => AsyncBody(
        value: ref.watch(bedLogProvider),
        builder: (events) => ContentList(
          children: [
            _StirCard(CareStatus.of(CareType.stir, events, settings, now)),
            const SectionTitle('足し物'),
            for (final type in CareType.values)
              if (type != CareType.stir)
                _AdditionCard(CareStatus.of(type, events, settings, now)),
            const SectionTitle('記録'),
            if (events.isEmpty)
              const Padding(
                padding: EdgeInsets.all(4),
                child: Text('まだ記録がありません。'),
              ),
            for (final event in events.take(_historyLimit))
              _HistoryTile(event, key: ValueKey(event.id)),
          ],
        ),
      ),
    );
  }
}

String _elapsedText(int days) => days <= 0 ? '今日' : '$days日前';

String _dueText(int days) => switch (days) {
  < 0 => '目安を${-days}日過ぎています',
  0 => '今日が目安です',
  1 => '次は明日',
  _ => '次は$days日後',
};

class _StirCard extends ConsumerWidget {
  const new(this.status);

  final CareStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (background, foreground) = status.isDue
        ? (colors.errorContainer, colors.onErrorContainer)
        : (colors.primaryContainer, colors.onPrimaryContainer);
    final elapsed = status.elapsedDays;
    final daysUntilDue = status.daysUntilDue;

    return Card(
      color: background,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('前回混ぜた日', style: TextStyle(color: foreground)),
            const SizedBox(height: 4),
            Text(
              elapsed == null ? '未記録' : _elapsedText(elapsed),
              style: theme.textTheme.displaySmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              [
                if (status.lastAt case final at?) formatDateTime(at),
                if (daysUntilDue != null) _dueText(daysUntilDue),
                if (elapsed == null) '混ぜたら記録すると、次の時期をお知らせします。',
              ].join('　'),
              style: TextStyle(color: foreground),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              icon: const Icon(Icons.check),
              label: const Text('今、混ぜた'),
              onPressed: () => _recordNow(context, ref),
            ),
            TextButton(
              onPressed: () => showFormSheet(
                context,
                const RecordCareSheet(type: CareType.stir),
              ),
              child: Text('日時を指定して記録', style: TextStyle(color: foreground)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _recordNow(BuildContext context, WidgetRef ref) async {
    final log = ref.read(bedLogProvider.notifier);
    final now = ref.read(clockProvider)();
    final event = BedEvent(
      id: now.microsecondsSinceEpoch,
      type: CareType.stir,
      at: now,
    );
    await saveWithFeedback(
      ScaffoldMessenger.of(context),
      () => log.add(event),
      message: '混ぜた記録をつけました',
      undo: () => log.remove(event.id),
    );
  }
}

class _AdditionCard extends StatelessWidget {
  const new(this.status);

  final CareStatus status;

  @override
  Widget build(BuildContext context) {
    final type = status.type;
    final elapsed = status.elapsedDays;
    final daysUntilDue = status.daysUntilDue;
    return Card(
      child: ListTile(
        leading: EmojiAvatar(type.emoji),
        title: Text(type.label),
        subtitle: Text(
          [
            if (elapsed == null) '未記録' else _elapsedText(elapsed),
            if (daysUntilDue != null) _dueText(daysUntilDue),
          ].join('・'),
          style: status.isDue
              ? TextStyle(color: Theme.of(context).colorScheme.error)
              : null,
        ),
        trailing: FilledButton.tonal(
          onPressed: () => showFormSheet(context, RecordCareSheet(type: type)),
          child: const Text('足した'),
        ),
      ),
    );
  }
}

class _HistoryTile extends ConsumerWidget {
  const new(this.event, {super.key});

  final BedEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = [
      formatDateTime(event.at),
      if (event.memo.isNotEmpty) event.memo,
    ];
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: EmojiAvatar(event.type.emoji),
      title: Text(
        event.grams == null
            ? event.type.label
            : '${event.type.label} ${event.grams}g',
      ),
      subtitle: Text(details.join('・')),
      trailing: IconButton(
        tooltip: '記録を削除',
        icon: const Icon(Icons.delete_outline),
        onPressed: () async {
          final log = ref.read(bedLogProvider.notifier);
          await saveWithFeedback(
            ScaffoldMessenger.of(context),
            () => log.remove(event.id),
            message: '記録を削除しました',
            undo: () => log.add(event),
          );
        },
      ),
    );
  }
}
