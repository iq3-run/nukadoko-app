import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nukadoko/core/clock.dart';
import 'package:nukadoko/core/ui.dart';
import 'package:nukadoko/core/when_tile.dart';
import 'package:nukadoko/features/bed/bed_event.dart';
import 'package:nukadoko/features/bed/bed_log_controller.dart';

class RecordCareSheet extends ConsumerStatefulWidget {
  const new({required this.type, super.key});

  final CareType type;

  @override
  ConsumerState<RecordCareSheet> createState() => _RecordCareSheetState();
}

class _RecordCareSheetState extends ConsumerState<RecordCareSheet> {
  final _grams = TextEditingController();
  final _memo = TextEditingController();
  late DateTime _at = ref.read(clockProvider)();
  bool _saving = false;

  @override
  void dispose() {
    _grams.dispose();
    _memo.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final event = BedEvent(
      id: ref.read(clockProvider)().microsecondsSinceEpoch,
      type: widget.type,
      at: _at,
      grams: int.tryParse(_grams.text),
      memo: _memo.text.trim(),
    );
    final log = ref.read(bedLogProvider.notifier);
    final saved = await saveWithFeedback(
      ScaffoldMessenger.of(context),
      () => log.add(event),
      message: '${widget.type.label}の記録をつけました',
      undo: () => log.remove(event.id),
    );
    if (!mounted) return;
    if (saved) {
      navigator.pop();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${type.emoji} ${type.label}を記録',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        WhenTile(
          label: '日時',
          value: _at,
          onChanged: (at) => setState(() => _at = at),
        ),
        if (type != CareType.stir) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _grams,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(5),
            ],
            decoration: const InputDecoration(
              labelText: '量（任意）',
              suffixText: 'g',
            ),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _memo,
          maxLength: 100,
          decoration: InputDecoration(
            labelText: 'メモ（任意）',
            hintText: type == CareType.spice ? '例: 唐辛子、昆布、山椒' : null,
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('記録する'),
        ),
      ],
    );
  }
}
