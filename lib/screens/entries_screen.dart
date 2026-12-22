import 'package:flutter/material.dart';

import '../l10n.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'form_screen.dart';

/// Список «Мои поездки» / «Мои планы».
class EntriesScreen extends StatefulWidget {
  final EntryKind kind;
  const EntriesScreen({super.key, required this.kind});

  @override
  State<EntriesScreen> createState() => _EntriesScreenState();
}

class _EntriesScreenState extends State<EntriesScreen> {
  final _query = TextEditingController();
  String _type = 'Все';
  int _sort = 0; // 0 — сначала новые, 1 — сначала старые, 2 — по названию
  String _show = 'Все'; // Все / Избранное / Архив

  static const _sorts = ['Сначала новые', 'Сначала старые', 'По названию'];
  static const _shows = ['Все', 'Избранное', 'Архив'];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool get _isTrip => widget.kind == EntryKind.trip;

  static final _notWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  static String _norm(String s) => s.toLowerCase().replaceAll('ё', 'е');

  /// Поиск по буквам: каждое слово запроса должно быть НАЧАЛОМ какого-нибудь слова
  /// в названии, месте или описании. Как только введённая буква не совпала,
  /// запись пропадает из списка («ноч» найдёт «Ночёвка», а «чёвка» — нет).
  bool _matches(Entry e, String query) {
    final words = _norm('${e.title} ${e.placeLabel} ${e.description}')
        .split(_notWord)
        .where((w) => w.isNotEmpty)
        .toList();
    final tokens =
        _norm(query).split(_notWord).where((t) => t.isNotEmpty);
    return tokens.every((t) => words.any((w) => w.startsWith(t)));
  }

  List<Entry> _visible(AppStore store) {
    final q = _query.text.trim();
    var list = store.byKind(widget.kind).where((e) {
      switch (_show) {
        case 'Избранное':
          return e.favorite && !e.archived;
        case 'Архив':
          return e.archived;
        default:
          return !e.archived;
      }
    }).toList();
    if (_type != 'Все') list = list.where((e) => e.type == _type).toList();
    if (q.isNotEmpty) list = list.where((e) => _matches(e, q)).toList();
    DateTime key(Entry e) => e.start ?? e.createdAt;
    switch (_sort) {
      case 1:
        list.sort((a, b) => key(a).compareTo(key(b)));
        break;
      case 2:
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      default:
        list.sort((a, b) => key(b).compareTo(key(a)));
    }
    return list;
  }

  void _openFilter() {
    // Выбор хранится временно и применяется только по кнопке «Применить».
    var tType = _type;
    var tSort = _sort;
    var tShow = _show;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(u(context, 56))),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          Widget chip(String text, bool sel, VoidCallback onTap) => GestureDetector(
                onTap: () {
                  onTap();
                  setSheet(() {});
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: u(ctx, 28), vertical: u(ctx, 14)),
                  decoration: BoxDecoration(
                    color: sel ? AppColors.green : AppColors.greenLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(tr(text),
                      style: ts(ctx, 22, color: sel ? Colors.white : AppColors.text)),
                ),
              );
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(u(ctx, 40), u(ctx, 36), u(ctx, 40), u(ctx, 30)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('Тип'), style: ts(ctx, 28, color: AppColors.green)),
                  SizedBox(height: u(ctx, 14)),
                  Wrap(
                    spacing: u(ctx, 14),
                    runSpacing: u(ctx, 14),
                    children: [
                      for (final t in ['Все', ...kTripTypes])
                        chip(t, tType == t, () => tType = t),
                    ],
                  ),
                  SizedBox(height: u(ctx, 34)),
                  Text(tr('Сортировка'), style: ts(ctx, 28, color: AppColors.green)),
                  SizedBox(height: u(ctx, 14)),
                  Wrap(
                    spacing: u(ctx, 14),
                    runSpacing: u(ctx, 14),
                    children: [
                      for (var i = 0; i < _sorts.length; i++)
                        chip(_sorts[i], tSort == i, () => tSort = i),
                    ],
                  ),
                  SizedBox(height: u(ctx, 34)),
                  Text(tr('Показывать'), style: ts(ctx, 28, color: AppColors.green)),
                  SizedBox(height: u(ctx, 14)),
                  Wrap(
                    spacing: u(ctx, 14),
                    runSpacing: u(ctx, 14),
                    children: [
                      for (final s in _shows) chip(s, tShow == s, () => tShow = s),
                    ],
                  ),
                  SizedBox(height: u(ctx, 40)),
                  BigButton(
                    text: 'Применить',
                    onTap: () {
                      setState(() {
                        _type = tType;
                        _sort = tSort;
                        _show = tShow;
                      });
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return Scaffold(
      // Клавиатура поиска не должна сжимать тело: иначе плюсик и надпись
      // «Нет результатов» сдвигаются вверх. При false viewInsets остаются
      // доступны в body, и кнопка «+» корректно скрывается ниже.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final list = _visible(store);
            return Stack(
              children: [
                Column(
                  children: [
                    PageHeader(title: tr(_isTrip ? 'Мои поездки' : 'Мои планы')),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: u(context, 48)),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: u(context, 64),
                              padding: EdgeInsets.symmetric(horizontal: u(context, 26)),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.search_rounded,
                                      color: AppColors.gray, size: u(context, 40)),
                                  SizedBox(width: u(context, 16)),
                                  Expanded(
                                    child: TextField(
                                      controller: _query,
                                      onChanged: (_) => setState(() {}),
                                      textInputAction: TextInputAction.search,
                                      style: ts(context, 23),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        border: InputBorder.none,
                                        hintText: tr('Поиск'),
                                        hintStyle: ts(context, 23, color: AppColors.gray),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: u(context, 10)),
                          GestureDetector(
                            onTap: _openFilter,
                            child: Container(
                              width: u(context, 64),
                              height: u(context, 64),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(u(context, 28)),
                              ),
                              child: Icon(Icons.tune_rounded,
                                  color: AppColors.gray, size: u(context, 40)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(u(context, 100), u(context, 36), 0, u(context, 14)),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_show != 'Все') ...[
                              Icon(
                                _show == 'Избранное'
                                    ? Icons.favorite_rounded
                                    : Icons.inventory_2_outlined,
                                color: AppColors.green,
                                size: u(context, 30),
                              ),
                              SizedBox(width: u(context, 10)),
                            ],
                            // Какой список перед нами: «Все», «Избранное» или «Архив»
                            // (и тип, если он выбран).
                            Text(
                              [tr(_show), if (_type != 'Все') tr(_type)].join(' · '),
                              style: ts(context, 22, weight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SyncBanner(show: list.isNotEmpty),
                    Expanded(
                      child: list.isEmpty
                          ? const EmptyNote()
                          : ListView.builder(
                              padding: EdgeInsets.fromLTRB(
                                u(context, 48),
                                0,
                                u(context, 48),
                                navTotal(context) + u(context, 150),
                              ),
                              itemCount: list.length,
                              itemBuilder: (_, i) =>
                                  EntryCard(entry: list[i], showHeart: _show != 'Избранное'),
                            ),
                    ),
                  ],
                ),
                // Пока открыта клавиатура (поиск), кнопка «+» скрыта.
                if (MediaQuery.viewInsetsOf(context).bottom == 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: navTotal(context) + u(context, 40),
                  child: Center(
                    child: GestureDetector(
                      onTap: () => Navigator.of(context, rootNavigator: true).push(
                        MaterialPageRoute(builder: (_) => FormScreen(kind: widget.kind)),
                      ),
                      child: Container(
                        width: u(context, 82),
                        height: u(context, 82),
                        decoration: BoxDecoration(
                          color: AppColors.green,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.add_rounded, color: Colors.white, size: u(context, 56)),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
