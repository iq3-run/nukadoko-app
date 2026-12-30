import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// An icon button that keeps firing while it is held down.
class RepeatingIconButton extends StatefulWidget {
  const new({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final IconData icon;

  /// Read by screen readers. Not a tooltip: that would claim the long press.
  final String label;
  final VoidCallback? onPressed;

  @override
  State<RepeatingIconButton> createState() => _RepeatingIconButtonState();
}

class _RepeatingIconButtonState extends State<RepeatingIconButton> {
  Timer? _timer;

  void _start() {
    widget.onPressed?.call();
    _timer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      // Null once the limit is reached.
      final onPressed = widget.onPressed;
      onPressed == null ? _stop() : onPressed();
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onLongPressStart: (_) => _start(),
    onLongPressEnd: (_) => _stop(),
    onLongPressCancel: _stop,
    excludeFromSemantics: true,
    child: IconButton.filledTonal(
      icon: Icon(widget.icon, semanticLabel: widget.label),
      onPressed: widget.onPressed,
    ),
  );
}
