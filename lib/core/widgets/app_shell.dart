import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';
import 'package:sparein_mobile/modules/devices/devices_page.dart';
import 'package:sparein_mobile/modules/diagnostics/diagnostics_page.dart';
import 'package:sparein_mobile/modules/guides/guides_page.dart';
import 'package:sparein_mobile/modules/parts/parts_page.dart';
import 'package:sparein_mobile/modules/journal/journal_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const _pages = [
    DevicesPage(),
    DiagnosticsPage(),
    GuidesPage(),
    PartsPage(),
    JournalPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      // garis atas blue/200 sesuai C28-BottomNav
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.blue200)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.smartphone_outlined),
              selectedIcon: Icon(Icons.smartphone),
              label: 'Perangkat',
            ),
            NavigationDestination(
              icon: Icon(Icons.medical_services_outlined),
              selectedIcon: Icon(Icons.medical_services),
              label: 'Diagnosa',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'Panduan',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Suku Cadang',
            ),
            NavigationDestination(
              icon: Icon(Icons.edit_note_outlined),
              selectedIcon: Icon(Icons.edit_note),
              label: 'Jurnal',
            ),
          ],
        ),
      ),
    );
  }
}
