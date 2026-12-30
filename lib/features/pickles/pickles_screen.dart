import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nukadoko/core/clock.dart';
import 'package:nukadoko/core/format.dart';
import 'package:nukadoko/core/ui.dart';
import 'package:nukadoko/features/pickles/pickle.dart';
import 'package:nukadoko/features/pickles/pickles_controller.dart';

const _finishedLimit = 30;

class PicklesScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    return AsyncBody(
      value: ref.watch(picklesProvider),
      builder: (all) {
        final active = [
          for (final p in all)
            if (p.finishedAt == null) p,
        ]..sort((a, b) => a.readyAt.compareTo(b.readyAt));
        final finished = [
          for (final p in all)
            if (p.finishedAt != null) p,
        ]..sort((a, b) => b.finishedAt!.compareTo(a.finishedAt!));

        return ContentList(
          children: [
            if (active.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Text(
                  '今漬けているものはありません。\n「漬ける」から追加できます。',
                  textAlign: TextAlign.center,
                ),
              ),
            for (final pickle in active)
              _PickleCard(pickle, now: now, key: ValueKey(pickle.id)),
            if (finished.isNotEmpty) const SectionTitle('取り出したもの'),
            for (final pickle in finished.take(_finishedLimit))
              _FinishedTile(pickle, key: ValueKey(pickle.id)),
          ],
        );
      },
    );
  }
}

class _PickleCard extends ConsumerWidget {
  const new(this.pickle, {required this.now, super.key});

  final Pickle pickle;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (label, color) = switch (pickle.stageAt(now)) {
      PickleStage.pickling => (
        'あと${formatRemaining(pickle.readyAt.difference(now))}',
        colors.primary,
      ),
      PickleStage.ready => ('食べごろです', colors.tertiary),
      PickleStage.over => ('漬かりすぎに注意', colors.error),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                EmojiAvatar(pickle.emoji),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pickle.name, style: theme.textTheme.titleMedium),
                      Text(
                        label,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<void>(
                  tooltip: 'その他',
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      onTap: () => _remove(context, ref, pickle),
                      child: const Text('記録を削除'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: pickle.progressAt(now),
              color: color,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              semanticsLabel: '漬かり具合',
            ),
            const SizedBox(height: 8),
            Text(
              '漬けてから${formatDuration(now.difference(pickle.startedAt))}'
              '（目安 ${formatHours(pickle.targetHours)}）',
            ),
            Text(
              '食べごろ ${formatDateTime(pickle.readyAt)}〜',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonal(
                onPressed: () => _finish(context, ref),
                child: const Text('取り出した'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    final pickles = ref.read(picklesProvider.notifier);
    final finishedAt = ref.read(clockProvider)();
    await saveWithFeedback(
      ScaffoldMessenger.of(context),
      () => pickles.setFinished(pickle.id, finishedAt),
      message: '${pickle.name}を取り出しました',
      undo: () => pickles.setFinished(pickle.id, null),
    );
  }
}

Future<void> _remove(BuildContext context, WidgetRef ref, Pickle pickle) async {
  final pickles = ref.read(picklesProvider.notifier);
  await saveWithFeedback(
    ScaffoldMessenger.of(context),
    () => pickles.remove(pickle.id),
    message: '${pickle.name}の記録を削除しました',
    undo: () => pickles.add(pickle),
  );
}

class _FinishedTile extends ConsumerWidget {
  const new(this.pickle, {super.key});

  final Pickle pickle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final finishedAt = pickle.finishedAt!;
    final pickledFor = formatDuration(finishedAt.difference(pickle.startedAt));
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: EmojiAvatar(pickle.emoji),
      title: Text(pickle.name),
      subtitle: Text('${formatDate(finishedAt)}・$pickledFor漬けた'),
      trailing: IconButton(
        tooltip: '記録を削除',
        icon: const Icon(Icons.delete_outline),
        onPressed: () => _remove(context, ref, pickle),
      ),
    );
  }
}
