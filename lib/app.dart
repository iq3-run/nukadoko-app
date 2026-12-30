import 'package:material_ui/material_ui.dart';
import 'package:nukadoko/core/theme.dart';
import 'package:nukadoko/features/notifications/notification_scheduler.dart';
import 'package:nukadoko/home_screen.dart';

class NukadokoApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ぬか床手帖',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    locale: const Locale('ja'),
    supportedLocales: const [Locale('ja')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: const NotificationScheduler(child: HomeScreen()),
  );
}
