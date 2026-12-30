import 'package:material_ui/material_ui.dart';
import 'package:nukadoko/core/ui.dart';
import 'package:nukadoko/features/bed/bed_screen.dart';
import 'package:nukadoko/features/guide/guide_screen.dart';
import 'package:nukadoko/features/notifications/notification_access_card.dart';
import 'package:nukadoko/features/pickles/pickles_screen.dart';
import 'package:nukadoko/features/pickles/start_pickle_sheet.dart';
import 'package:nukadoko/features/settings/settings_sheet.dart';

class HomeScreen extends StatefulWidget {
  const new({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _titles = ['ぬか床', '漬け込み', '食材ガイド'];
  static const _picklesTab = 1;

  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_titles[_tab]),
      actions: [
        IconButton(
          tooltip: '設定',
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => showFormSheet(context, const SettingsSheet()),
        ),
      ],
    ),
    body: Column(
      children: [
        const NotificationAccessCard(),
        Expanded(
          child: switch (_tab) {
            0 => const BedScreen(),
            _picklesTab => const PicklesScreen(),
            _ => GuideScreen(
              onStarted: () => setState(() => _tab = _picklesTab),
            ),
          },
        ),
      ],
    ),
    floatingActionButton: _tab == _picklesTab
        ? FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: const Text('漬ける'),
            onPressed: () => showFormSheet(context, const StartPickleSheet()),
          )
        : null,
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (tab) => setState(() => _tab = tab),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.inventory_2_outlined),
          selectedIcon: Icon(Icons.inventory_2),
          label: 'ぬか床',
        ),
        NavigationDestination(
          icon: Icon(Icons.hourglass_empty),
          selectedIcon: Icon(Icons.hourglass_bottom),
          label: '漬け込み',
        ),
        NavigationDestination(
          icon: Icon(Icons.menu_book_outlined),
          selectedIcon: Icon(Icons.menu_book),
          label: '食材ガイド',
        ),
      ],
    ),
  );
}
