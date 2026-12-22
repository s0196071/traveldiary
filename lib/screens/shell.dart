import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../models.dart';
import '../theme.dart';
import 'entries_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _settingsNav = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final nav = _settingsNav.currentState;
        if (_index == 2 && nav != null && nav.canPop()) {
          nav.pop();
        } else if (_index != 0) {
          setState(() => _index = 0);
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            IndexedStack(
              index: _index,
              children: [
                const EntriesScreen(kind: EntryKind.trip),
                const EntriesScreen(kind: EntryKind.plan),
                Navigator(
                  key: _settingsNav,
                  onGenerateRoute: (s) =>
                      MaterialPageRoute(settings: s, builder: (_) => const SettingsScreen()),
                ),
              ],
            ),
            if (!keyboardOpen)
              Positioned(
                left: u(context, 50),
                right: u(context, 48),
                bottom: navBottom(context),
                child: _BottomNav(
                  index: _index,
                  onTap: (i) {
                    if (i == _index && i == 2) {
                      _settingsNav.currentState?.popUntil((r) => r.isFirst);
                    }
                    setState(() => _index = i);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _BottomNav({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    Widget item(int i, IconData off, IconData on, String label) {
      final sel = index == i;
      final color = sel ? AppColors.green : AppColors.gray;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTap(i),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(sel ? on : off, color: color, size: u(context, 46)),
              SizedBox(height: u(context, 4)),
              Text(tr(label), style: ts(context, 21, color: color)),
            ],
          ),
        ),
      );
    }

    return Container(
      height: u(context, 128),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 2))],
      ),
      child: Row(
        children: [
          item(0, Icons.map_outlined, Icons.map, 'Поездки'),
          item(1, Icons.push_pin_outlined, Icons.push_pin, 'Планы'),
          item(2, Icons.settings_outlined, Icons.settings, 'Настройки'),
        ],
      ),
    );
  }
}
