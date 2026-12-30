import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nukadoko/core/clock.dart';
import 'package:nukadoko/core/ui.dart';
import 'package:nukadoko/features/guide/food.dart';
import 'package:nukadoko/features/guide/foods.dart';
import 'package:nukadoko/features/pickles/start_pickle_sheet.dart';
import 'package:nukadoko/features/settings/settings.dart';
import 'package:nukadoko/features/settings/settings_controller.dart';

class GuideScreen extends ConsumerWidget {
  const new({required this.onStarted, super.key});

  /// Called after something was put in the bed from here.
  final VoidCallback onStarted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(nowProvider.select((now) => now.month));
    final location =
        ref.watch(settingsProvider).value?.location ?? BedLocation.room;
    Widget card(Food food) => _FoodCard(
      food,
      location: location,
      onStarted: onStarted,
      key: ValueKey(food.name),
    );

    return ContentList(
      children: [
        SectionTitle('$month月が旬'),
        for (final food in foods)
          if (food.inSeason(month)) card(food),
        const SectionTitle('その他の食材'),
        for (final food in foods)
          if (!food.inSeason(month)) card(food),
        Padding(
          padding: const EdgeInsets.all(4),
          child: Text(
            '時間は一般的な目安です（常温は20〜25℃を想定）。ぬか床の状態、食材の大きさ、'
            '気温で変わるので、味を見ながら調整してください。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

String _hoursText(Food food, BedLocation location) {
  final hours = food.hoursFor(location);
  return '${location.label} ${hours.min}〜${hours.max}時間';
}

class _FoodCard extends StatelessWidget {
  const new(
    this.food, {
    required this.location,
    required this.onStarted,
    super.key,
  });

  final Food food;
  final BedLocation location;
  final VoidCallback onStarted;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        leading: EmojiAvatar(food.emoji),
        title: Text(food.name),
        subtitle: Text(_hoursText(food, location)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(food.prep),
          const SizedBox(height: 8),
          Text(
            [for (final l in BedLocation.values) _hoursText(food, l)]
                .join(' / '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: () => showFormSheet(
              context,
              StartPickleSheet(food: food, onStarted: onStarted),
            ),
            child: const Text('これを漬ける'),
          ),
        ],
      ),
    );
  }
}
