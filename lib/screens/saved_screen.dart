import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';

enum SavedMode { archive, favorites }

/// «Архив» и «Избранное» с переключателем Поездки / Планы.
class SavedScreen extends StatefulWidget {
  final SavedMode mode;
  const SavedScreen({super.key, required this.mode});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final isArchive = widget.mode == SavedMode.archive;
    final kind = _tab == 0 ? EntryKind.trip : EntryKind.plan;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            PageHeader(title: isArchive ? 'Архив' : 'Избранное', back: true),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: u(context, 48)),
              child: SegmentedSwitch(index: _tab, onChanged: (i) => setState(() => _tab = i)),
            ),
            SizedBox(height: u(context, 30)),
            Expanded(
              child: ListenableBuilder(
                listenable: store,
                builder: (context, _) {
                  final list = store
                      .byKind(kind)
                      .where((e) => isArchive ? e.archived : (e.favorite && !e.archived))
                      .toList()
                    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
                  if (list.isEmpty) return const EmptyNote();
                  return ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                        u(context, 48), 0, u(context, 48), navTotal(context) + u(context, 20)),
                    itemCount: list.length,
                    itemBuilder: (_, i) => EntryCard(entry: list[i]),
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
