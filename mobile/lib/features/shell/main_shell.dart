import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../calendar/calendar_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../garden/garden_screen.dart';
import '../more/more_screen.dart';
import '../tasks/task_list_screen.dart';

/// Floating dark pill navigation: Home, Tasks, Plan, Garden, You.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  // Changing the key forces the tab to reload when it is reopened, so data stays fresh.
  final _reloadKeys = List.generate(5, (_) => UniqueKey());

  void _select(int i) => setState(() {
        _reloadKeys[i] = UniqueKey();
        _index = i;
      });

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.checklist_rounded, Icons.checklist_rounded, 'Tasks'),
    (Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Plan'),
    (Icons.park_outlined, Icons.park_rounded, 'Garden'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'You'),
  ];

  @override
  Widget build(BuildContext context) {
    final tabs = [
      DashboardScreen(key: _reloadKeys[0], onOpenTab: _select),
      TaskListScreen(key: _reloadKeys[1]),
      CalendarScreen(key: _reloadKeys[2]),
      GardenScreen(key: _reloadKeys[3]),
      MoreScreen(key: _reloadKeys[4]),
    ];
    return Scaffold(
      extendBody: true, // content scrolls behind the floating bar
      body: tabs[_index],
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.only(bottom: 12),
        child: Center(
          heightFactor: 1,
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: WillowColors.forest,
              borderRadius: BorderRadius.circular(34),
              boxShadow: [
                BoxShadow(color: WillowColors.forest.withValues(alpha: .3), blurRadius: 24, offset: const Offset(0, 10)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < _items.length; i++) _NavItem(item: _items[i], active: i == _index, onTap: () => _select(i)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final (IconData, IconData, String) item;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({required this.item, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (icon, activeIcon, label) = item;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          height: 48,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: EdgeInsets.symmetric(horizontal: active ? 16 : 12),
          decoration: BoxDecoration(
            color: active ? WillowColors.onForest : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(active ? activeIcon : icon, size: 23, color: active ? WillowColors.forest : WillowColors.sage),
              if (active) ...[
                const SizedBox(width: 6),
                Text(label, style: const TextStyle(color: WillowColors.forest, fontWeight: FontWeight.w700)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
