import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const _maxContentWidth = 640.0;

/// Runs a write and tells the user how it went. Returns whether it worked.
Future<bool> saveWithFeedback(
  ScaffoldMessengerState messenger,
  Future<void> Function() save, {
  String? message,
  Future<void> Function()? undo,
}) async {
  try {
    await save();
  } on Object catch (e) {
    debugPrint('Saving failed: $e');
    messenger
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(content: Text('保存できませんでした')));
    return false;
  }
  if (message != null) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          persist: false,
          action: undo == null
              ? null
              : SnackBarAction(
                  label: '元に戻す',
                  onPressed: () => saveWithFeedback(messenger, undo),
                ),
        ),
      );
  }
  return true;
}

Future<void> showFormSheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: child,
      ),
    );

/// Asks for a date and a time up to [now]; null when cancelled.
Future<DateTime?> pickPastDateTime(
  BuildContext context, {
  required DateTime initial,
  required DateTime now,
}) async {
  final date = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(now.year - 1),
    lastDate: now,
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
  );
  if (time == null) return null;
  final picked = DateTime(
    date.year,
    date.month,
    date.day,
    time.hour,
    time.minute,
  );
  return picked.isAfter(now) ? now : picked;
}

/// Loading and error states shared by the screens. Keeps showing the last
/// good value if there is one.
class AsyncBody<T> extends StatelessWidget {
  const new({required this.value, required this.builder, super.key});

  final AsyncValue<T> value;
  final Widget Function(T value) builder;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) return builder(value.value as T);
    if (value.hasError) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            '記録を読み込めませんでした。\n記録を守るため、この状態では保存も行いません。',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return const Center(child: CircularProgressIndicator());
  }
}

/// A scrolling column that stays readable on tablets.
class ContentList extends StatelessWidget {
  const new({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final extra = (constraints.maxWidth - _maxContentWidth) / 2;
      final side = extra > 16 ? extra : 16.0;
      return ListView(
        // Leaves room for the floating action button.
        padding: EdgeInsets.fromLTRB(side, 8, side, 96),
        children: children,
      );
    },
  );
}

class SectionTitle extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class EmojiAvatar extends StatelessWidget {
  const new(this.emoji, {super.key});

  final String emoji;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: ExcludeSemantics(
      child: Text(emoji, style: const TextStyle(fontSize: 20)),
    ),
  );
}
