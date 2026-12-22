import 'package:flutter/material.dart';

import '../l10n.dart';
import '../palette.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Настройки → Оформление: выбор цветового стиля приложения.
class ThemeScreen extends StatelessWidget {
  const ThemeScreen({super.key});

  Widget _dot(BuildContext c, Color color) => Container(
        width: u(c, 40),
        height: u(c, 40),
        margin: EdgeInsets.only(right: u(c, 8)),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0x22000000)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = context;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const PageHeader(title: 'Оформление', back: true),
            Expanded(
              child: ListenableBuilder(
                listenable: ThemeStore.instance,
                builder: (context, _) {
                  final cur = ThemeStore.instance.current;
                  return ListView(
                    padding: EdgeInsets.fromLTRB(u(c, 50), 0, u(c, 48), u(c, 30)),
                    children: [
                      for (final p in kPalettes)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => ThemeStore.instance.select(p),
                          child: Container(
                            height: u(c, 92),
                            margin: EdgeInsets.only(bottom: u(c, 15)),
                            padding: EdgeInsets.only(left: u(c, 30), right: u(c, 30)),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.all(Radius.circular(999)),
                            ),
                            child: Row(
                              children: [
                                _dot(c, p.bg),
                                _dot(c, p.accent),
                                _dot(c, p.accentLight),
                                SizedBox(width: u(c, 14)),
                                Expanded(child: Text(tr(p.name), style: ts(c, 25))),
                                if (p.id == cur.id)
                                  Icon(Icons.check_circle_rounded,
                                      color: AppColors.green, size: u(c, 40)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
