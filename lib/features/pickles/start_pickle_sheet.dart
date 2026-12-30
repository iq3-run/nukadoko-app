import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nukadoko/core/clock.dart';
import 'package:nukadoko/core/format.dart';
import 'package:nukadoko/core/repeating_icon_button.dart';
import 'package:nukadoko/core/ui.dart';
import 'package:nukadoko/core/when_tile.dart';
import 'package:nukadoko/features/guide/food.dart';
import 'package:nukadoko/features/guide/foods.dart';
import 'package:nukadoko/features/pickles/pickle.dart';
import 'package:nukadoko/features/pickles/pickles_controller.dart';
import 'package:nukadoko/features/settings/settings.dart';
import 'package:nukadoko/features/settings/settings_controller.dart';

const _customEmoji = '🥗';
const _customHours = 12;

class StartPickleSheet extends ConsumerStatefulWidget {
  const new({this.food, this.onStarted, super.key});

  final Food? food;
  final VoidCallback? onStarted;

  @override
  ConsumerState<StartPickleSheet> createState() => _StartPickleSheetState();
}

class _StartPickleSheetState extends ConsumerState<StartPickleSheet> {
  final _name = TextEditingController();
  late final List<Food> _choices = foodsBySeason(
    foods,
    ref.read(clockProvider)().month,
  );
  late DateTime _startedAt = ref.read(clockProvider)();

  /// Null for something that isn't in the guide.
  late Food? _food = widget.food ?? _choices.first;

  /// Null until the user changes the suggested time.
  int? _editedHours;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _select(Food? food) => setState(() {
    _food = food;
    _editedHours = null;
  });

  Future<void> _save(HourRange? range, int hours) async {
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final food = _food;
    final pickle = Pickle(
      id: ref.read(clockProvider)().microsecondsSinceEpoch,
      name: food?.name ?? _name.text.trim(),
      emoji: food?.emoji ?? _customEmoji,
      startedAt: _startedAt,
      targetHours: hours,
      // Without a guide entry, or beyond its range, allow half as long again.
      limitHours: max(range?.max ?? 0, (hours * 1.5).ceil()),
    );
    final saved = await saveWithFeedback(
      ScaffoldMessenger.of(context),
      () => ref.read(picklesProvider.notifier).add(pickle),
      message: '${pickle.name}を漬け始めました',
    );
    if (!mounted) return;
    if (saved) {
      navigator.pop();
      widget.onStarted?.call();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final location =
        ref.watch(settingsProvider).value?.location ?? BedLocation.room;
    final food = _food;
    final range = food?.hoursFor(location);
    final hours = _editedHours ?? range?.min ?? _customHours;
    final canSave = food != null || _name.text.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('漬ける', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        DropdownButtonFormField<Food?>(
          initialValue: food,
          isExpanded: true,
          decoration: const InputDecoration(labelText: '食材'),
          items: [
            for (final f in _choices)
              DropdownMenuItem(value: f, child: Text('${f.emoji} ${f.name}')),
            const DropdownMenuItem(child: Text('$_customEmoji その他（自分で入力）')),
          ],
          onChanged: _select,
        ),
        if (food == null) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            maxLength: 30,
            decoration: const InputDecoration(labelText: '食材の名前'),
            onChanged: (_) => setState(() {}),
          ),
        ],
        const SizedBox(height: 8),
        WhenTile(
          label: '漬け始め',
          value: _startedAt,
          onChanged: (at) => setState(() => _startedAt = at),
        ),
        Row(
          children: [
            const Expanded(child: Text('漬ける時間')),
            RepeatingIconButton(
              label: '短くする',
              icon: Icons.remove,
              onPressed: hours <= minPickleHours
                  ? null
                  : () => setState(
                      () => _editedHours = stepPickleHours(hours, up: false),
                    ),
            ),
            SizedBox(
              width: 104,
              child: Text(
                formatHours(hours),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            RepeatingIconButton(
              label: '長くする',
              icon: Icons.add,
              onPressed: hours >= maxPickleHours
                  ? null
                  : () => setState(
                      () => _editedHours = stepPickleHours(hours, up: true),
                    ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (range != null)
          Text(
            '${location.label}の目安は${range.min}〜${range.max}時間です。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        Text('食べごろ: ${formatDateTime(_startedAt.add(Duration(hours: hours)))}'),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: canSave && !_saving ? () => _save(range, hours) : null,
          child: const Text('漬け始める'),
        ),
      ],
    );
  }
}
