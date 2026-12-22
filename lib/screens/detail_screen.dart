import 'dart:io';

import 'package:flutter/material.dart';

import '../l10n.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Просмотр поездки / плана (карусель фото, плашки с данными, описание).
class DetailScreen extends StatefulWidget {
  final String entryId;
  const DetailScreen({super.key, required this.entryId});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final _pages = PageController();
  bool _expanded = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Widget _pill(BuildContext c, IconData icon, String text, {bool muted = false, String? sub}) {
    // Высота плашки минимальная 73, но если текст не помещается
    // (длинное место, даты), плашка растягивается вниз.
    return Container(
      constraints: BoxConstraints(minHeight: u(c, 73)),
      padding: EdgeInsets.only(
          left: u(c, 10), right: u(c, 14), top: u(c, 6), bottom: u(c, 6)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Row(
        children: [
          IconCircle(icon, size: 54, iconSize: 30),
          SizedBox(width: u(c, 18)),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Во всех плашках основной текст одного размера.
                Text(
                  tr(text),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: ts(c, 21, color: muted ? AppColors.gray : AppColors.text),
                ),
                if (sub != null)
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(c, 16, color: AppColors.gray, weight: FontWeight.w600),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Даты в плашке: период переносится на вторую строку по тире,
  /// чтобы текст был того же размера, что и в остальных плашках.
  String? _dates(Entry e) {
    final s = e.start, d = e.end;
    if (s == null) return null;
    if (d == null || fmtDate(s) == fmtDate(d)) return fmtDate(s);
    return '${fmtDate(s)} –\n${fmtDate(d)}';
  }

  Widget _circleArrow(BuildContext c, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: u(c, 46),
        height: u(c, 46),
        decoration: BoxDecoration(color: AppColors.greenLight, shape: BoxShape.circle),
        child: Icon(icon, color: AppColors.green, size: u(c, 30)),
      ),
    );
  }

  void _openViewer(Entry e, int initial) {
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _PhotoViewer(photos: e.photos, initial: initial),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final e = store.byId(widget.entryId);
            if (e == null) return const SizedBox.shrink();

            final pillH = u(context, 73);
            final gap = u(context, 15.5);
            final photosH = pillH * 6 + gap * 5;

            final pills = <Widget>[
              _pill(context, Icons.location_on_outlined,
                  e.place?.label ?? tr('Место не выбрано'),
                  muted: e.place == null, sub: e.place?.coordsSub),
              _pill(context, Icons.event_note_outlined, _dates(e) ?? tr('Дата не выбрана'),
                  muted: e.dateLabel == null),
              _pill(context, Icons.attach_money_rounded,
                  e.budget != null ? fmtMoney(e.budget!) : tr('Не указан'),
                  muted: e.budget == null),
              _pill(context, Icons.person_add_alt_outlined,
                  e.people != null ? fmtPeople(e.people!) : tr('Не указано'),
                  muted: e.people == null),
              _pill(context, Icons.business_center_outlined, e.type == null ? tr('Тип не указан') : tr(e.type!),
                  muted: e.type == null),
              _pill(context, Icons.bed_outlined, e.lodging == null ? tr('Жильё не указано') : tr(e.lodging!),
                  muted: e.lodging == null),
              if (_expanded)
                _pill(context, Icons.directions_car_outlined,
                    e.transport == null ? tr('Транспорт не указан') : tr(e.transport!),
                    muted: e.transport == null),
            ];

            final count = e.photos.isEmpty ? 1 : e.photos.length;

            return Column(
              children: [
                PageHeader(title: e.title, back: true),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                        u(context, 50), 0, u(context, 48), u(context, 50)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: u(context, 293),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (var i = 0; i < pills.length; i++) ...[
                                    if (i > 0) SizedBox(height: gap),
                                    pills[i],
                                  ],
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => setState(() => _expanded = !_expanded),
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                          left: u(context, 22), top: u(context, 6)),
                                      child: Icon(
                                        _expanded
                                            ? Icons.keyboard_arrow_up_rounded
                                            : Icons.keyboard_arrow_down_rounded,
                                        color: AppColors.green,
                                        size: u(context, 52),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: u(context, 38)),
                            SizedBox(
                              width: u(context, 294),
                              height: photosH,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Positioned.fill(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(u(context, 48)),
                                      child: PageView.builder(
                                        controller: _pages,
                                        itemCount: count,
                                        itemBuilder: (_, i) => GestureDetector(
                                          onTap: e.photos.isEmpty ? null : () => _openViewer(e, i),
                                          child: CoverImage(
                                            e.photos.isEmpty ? null : e.photos[i],
                                            cacheWidth: 1200,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (count > 1) ...[
                                    Positioned(
                                      left: -u(context, 23),
                                      top: photosH / 2 - u(context, 23),
                                      child: _circleArrow(
                                        context,
                                        Icons.arrow_back_rounded,
                                        () => _pages.previousPage(
                                            duration: const Duration(milliseconds: 280),
                                            curve: Curves.easeOut),
                                      ),
                                    ),
                                    Positioned(
                                      right: -u(context, 23),
                                      top: photosH / 2 - u(context, 23),
                                      child: _circleArrow(
                                        context,
                                        Icons.arrow_forward_rounded,
                                        () => _pages.nextPage(
                                            duration: const Duration(milliseconds: 280),
                                            curve: Curves.easeOut),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: u(context, 24)),
                        if (e.description.trim().isNotEmpty)
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(u(context, 26)),
                            decoration: cardDeco(context, 54),
                            child: Text(
                              e.description.trim(),
                              textAlign: TextAlign.justify,
                              style: ts(context, 23, weight: FontWeight.w600, height: 1.3),
                            ),
                          ),
                      ],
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

class _PhotoViewer extends StatefulWidget {
  final List<String> photos;
  final int initial;
  const _PhotoViewer({required this.photos, required this.initial});

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final PageController _c = PageController(initialPage: widget.initial);
  late int _i = widget.initial;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_i + 1} / ${widget.photos.length}'),
      ),
      body: PageView.builder(
        controller: _c,
        itemCount: widget.photos.length,
        onPageChanged: (i) => setState(() => _i = i),
        itemBuilder: (_, i) => InteractiveViewer(
          child: Center(
            child: Image.file(
              File(widget.photos[i]),
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 64),
            ),
          ),
        ),
      ),
    );
  }
}
