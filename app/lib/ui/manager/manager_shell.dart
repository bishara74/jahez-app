import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../core/jahez_mark.dart';
import '../core/tokens.dart';
import '../staff/staff_screen.dart';
import 'dashboard_screen.dart';

/// A manager's app: the numbers, and the same kitchen board the staff use.
class ManagerShell extends StatefulWidget {
  const ManagerShell({super.key});

  @override
  State<ManagerShell> createState() => _ManagerShellState();
}

class _ManagerShellState extends State<ManagerShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final destinations = [
      (Icons.insights_outlined, Icons.insights, l.dashTab),
      (Icons.soup_kitchen_outlined, Icons.soup_kitchen, l.kitchenTitle),
    ];
    // Only the open tab is built, so the other one doesn't keep fetching.
    final body = _tab == 0 ? const DashboardScreen() : const StaffScreen();
    void go(int i) => setState(() => _tab = i);

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 900) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _tab,
                  onDestinationSelected: go,
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: Jz.surface,
                  indicatorColor: Jz.ink.withValues(alpha: 0.10),
                  leading: const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: JahezMark(size: 44)),
                  destinations: [
                    for (final d in destinations)
                      NavigationRailDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: Text(d.$3)),
                  ],
                ),
                Expanded(child: body),
              ],
            ),
          );
        }
        return Scaffold(
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: go,
            destinations: [
              for (final d in destinations)
                NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
            ],
          ),
        );
      },
    );
  }
}
