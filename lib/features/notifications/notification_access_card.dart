import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nukadoko/features/notifications/notification_scheduler.dart';
import 'package:nukadoko/features/notifications/notification_service.dart';
import 'package:nukadoko/features/settings/settings_controller.dart';

/// Shown while the system keeps notifications from arriving on time.
class NotificationAccessCard extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<NotificationAccessCard> createState() =>
      _NotificationAccessCardState();
}

class _NotificationAccessCardState
    extends ConsumerState<NotificationAccessCard> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    final wanted =
        ref.watch(settingsProvider).value?.notificationsEnabled ?? false;
    final access = ref.watch(notificationAccessProvider).value;
    if (_dismissed ||
        !wanted ||
        access == null ||
        access == NotificationAccess.full) {
      return const SizedBox.shrink();
    }

    final blocked = access == NotificationAccess.blocked;
    return MaterialBanner(
      leading: const Icon(Icons.notifications_off_outlined),
      content: Text(
        blocked
            ? '通知が許可されていません。端末の設定で、このアプリの通知を許可してください。'
            : 'アプリを閉じている間、通知が大きく遅れることがあります。'
                  '「アラームとリマインダー」を許可すると、時刻どおりに届きます。',
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() => _dismissed = true),
          child: const Text('あとで'),
        ),
        if (!blocked)
          TextButton(
            onPressed: () =>
                ref.read(notificationServiceProvider).requestExactAlarms(),
            child: const Text('許可する'),
          ),
      ],
    );
  }
}
