import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nukadoko/core/clock.dart';
import 'package:nukadoko/core/format.dart';
import 'package:nukadoko/core/ui.dart';

/// A form row showing a past date and time, tapped to change it.
class WhenTile extends ConsumerWidget {
  const new({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.schedule),
    title: Text(label),
    subtitle: Text(formatDateTime(value)),
    trailing: const Text('変更'),
    onTap: () async {
      final picked = await pickPastDateTime(
        context,
        initial: value,
        now: ref.read(clockProvider)(),
      );
      if (picked != null && context.mounted) onChanged(picked);
    },
  );
}
