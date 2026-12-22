import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n.dart';
import '../models.dart';
import '../services/photo_service.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'map_picker_screen.dart';

/// Создание / редактирование поездки или плана.
class FormScreen extends StatefulWidget {
  final EntryKind kind;
  final Entry? existing;
  const FormScreen({super.key, required this.kind, this.existing});

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> {
  late final TextEditingController _title;
  late final TextEditingController _desc;
  Place? _place;
  DateTime? _start;
  DateTime? _end;
  late List<String> _photos;
  String? _type;
  String? _transport;
  String? _lodging;
  int? _budget;
  int? _people;
  bool _moreOpen = false;

  bool get _isTrip => widget.kind == EntryKind.trip;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _desc = TextEditingController(text: e?.description ?? '');
    _place = e?.place;
    _start = e?.start;
    _end = e?.end;
    _photos = List.of(e?.photos ?? const <String>[]);
    _type = e?.type;
    _transport = e?.transport;
    _lodging = e?.lodging;
    _budget = e?.budget;
    _people = e?.people;
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  // ───────── действия ─────────

  Future<void> _addPhotos() async {
    final left = AppConfig.maxPhotos - _photos.length;
    if (left <= 0) {
      showSnack(
          context, trf('Можно добавить не больше {max} фотографий', {'max': AppConfig.maxPhotos}));
      return;
    }
    final source = await pickPhotoSource(context);
    if (source == null || !mounted) return;
    try {
      final List<String> added;
      if (source == PhotoSource.camera) {
        final one = await PhotoService.takePhoto();
        added = one == null ? [] : [one];
      } else {
        added = await PhotoService.pickMany(left);
      }
      if (!mounted || added.isEmpty) return;
      setState(() => _photos.addAll(added));
    } catch (_) {
      if (mounted) {
        showSnack(
            context,
            source == PhotoSource.camera
                ? tr('Не удалось открыть камеру')
                : tr('Не удалось получить доступ к галерее'));
      }
    }
  }

  void _managePhotos() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(u(context, 56))),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final size = (MediaQuery.sizeOf(ctx).width - u(ctx, 80) - u(ctx, 24)) / 3;
          final tile = math.min(size, 170.0);
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(u(ctx, 40), u(ctx, 36), u(ctx, 40), u(ctx, 30)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trf('Фотографии ({count}/{max})',
                      {'count': _photos.length, 'max': AppConfig.maxPhotos}),
                      style: ts(ctx, 28, color: AppColors.green)),
                  SizedBox(height: u(ctx, 6)),
                  Text(tr('Нажмите на фото, чтобы сделать его обложкой'),
                      style: ts(ctx, 19, color: AppColors.gray, weight: FontWeight.w500)),
                  SizedBox(height: u(ctx, 20)),
                  Wrap(
                    spacing: u(ctx, 12),
                    runSpacing: u(ctx, 12),
                    children: [
                      for (var i = 0; i < _photos.length; i++)
                        GestureDetector(
                          onTap: () {
                            if (i == 0) return;
                            setState(() => _photos.insert(0, _photos.removeAt(i)));
                            setSheet(() {});
                          },
                          child: SizedBox(
                            width: tile,
                            height: tile,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(u(ctx, 30)),
                                  child: CoverImage(_photos[i], cacheWidth: 400),
                                ),
                                if (i == 0)
                                  Positioned(
                                    left: 6,
                                    bottom: 6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.green,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(tr('Обложка'),
                                          style: ts(ctx, 17, color: Colors.white)),
                                    ),
                                  ),
                                Positioned(
                                  right: 4,
                                  top: 4,
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() => _photos.removeAt(i));
                                      setSheet(() {});
                                    },
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.close, color: Colors.white, size: 18),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_photos.length < AppConfig.maxPhotos)
                        GestureDetector(
                          onTap: () async {
                            await _addPhotos();
                            setSheet(() {});
                          },
                          child: Container(
                            width: tile,
                            height: tile,
                            decoration: BoxDecoration(
                              color: AppColors.greenLight,
                              borderRadius: BorderRadius.circular(u(ctx, 30)),
                            ),
                            child: Icon(Icons.add_rounded,
                                color: AppColors.green, size: u(ctx, 60)),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickPlace() async {
    final res = await Navigator.of(context).push<Place>(
      MaterialPageRoute(builder: (_) => MapPickerScreen(initial: _place)),
    );
    if (res != null && mounted) setState(() => _place = res);
  }

  Future<void> _pickDate() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: _start == null
          ? null
          : DateTimeRange(start: _start!, end: _end ?? _start!),
      helpText: tr('Выберите даты'),
      saveText: tr('Готово'),
    );
    if (range != null && mounted) {
      setState(() {
        _start = range.start;
        _end = range.end;
      });
    }
  }

  Future<void> _pickType() async {
    final r = await pickOption(context, title: 'Тип поездки', options: kTripTypes, current: _type);
    if (r != null && mounted) setState(() => _type = r.value);
  }

  Future<void> _pickTransport() async {
    final r = await pickOption(context, title: 'Транспорт', options: kTransports, current: _transport);
    if (r != null && mounted) setState(() => _transport = r.value);
  }

  Future<void> _pickLodging() async {
    final r = await pickOption(context, title: 'Место проживания', options: kLodgings, current: _lodging);
    if (r != null && mounted) setState(() => _lodging = r.value);
  }

  Future<void> _pickBudget() async {
    final r = await pickNumber(context,
        title: _isTrip ? 'Расходы' : 'Бюджет', current: _budget, suffix: '₽');
    if (r != null && mounted) setState(() => _budget = r.value);
  }

  Future<void> _pickPeople() async {
    final r = await pickNumber(context,
        title: 'Количество человек', current: _people, min: 1);
    if (r != null && mounted) setState(() => _people = r.value);
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) return showSnack(context, 'Напишите название');
    if (_place == null) return showSnack(context, 'Добавьте место на карте');
    if (_isTrip && _start == null) return showSnack(context, 'Выберите дату поездки');
    if (AppConfig.requirePhoto && _photos.isEmpty) {
      return showSnack(context, 'Добавьте хотя бы одну фотографию');
    }
    final old = widget.existing;
    final entry = Entry(
      id: old?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      kind: widget.kind,
      title: title,
      country: _place!.country,
      city: _place!.city,
      lat: _place!.lat,
      lng: _place!.lng,
      start: _start,
      end: _end,
      description: _desc.text.trim(),
      photos: List.of(_photos),
      type: _type,
      budget: _budget,
      people: _people,
      transport: _transport,
      lodging: _lodging,
      favorite: old?.favorite ?? false,
      archived: old?.archived ?? false,
      createdAt: old?.createdAt ?? DateTime.now(),
    );
    AppStore.instance.upsert(entry);
    Navigator.of(context).pop();
  }

  // ───────── построение интерфейса ─────────

  InputDecoration _fieldDeco(String hint) => InputDecoration(
    isDense: true,
    border: InputBorder.none,
    contentPadding: EdgeInsets.zero,
    hintText: tr(hint),
    hintStyle: ts(context, 21, color: AppColors.gray),
  );

  Widget _sub(String? value, String hint) => Text(
    tr(value ?? hint),
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: ts(context, 21, color: value == null ? AppColors.gray : AppColors.text),
  );

  Widget _photoCard() {
    final c = context;
    return Container(
      margin: EdgeInsets.only(bottom: u(c, 14)),
      padding: EdgeInsets.all(u(c, 26)),
      decoration: cardDeco(c),
      child: Row(
        children: [
          GestureDetector(
            onTap: _photos.isEmpty ? _addPhotos : _managePhotos,
            child: SizedBox(
              width: u(c, 276),
              height: u(c, 186),
              child: CustomPaint(
                painter: DashedBorderPainter(
                  color: AppColors.gray,
                  radius: u(c, 50),
                  strokeWidth: u(c, 2.5),
                  dash: u(c, 10),
                  gap: u(c, 8),
                ),
                child: Padding(
                  padding: EdgeInsets.all(u(c, 3)),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(u(c, 47)),
                    child: _photos.isEmpty
                        ? Container(
                      color: AppColors.greenLight,
                      alignment: Alignment.center,
                      child: Icon(Icons.photo_camera_outlined,
                          color: AppColors.green, size: u(c, 64)),
                    )
                        : Stack(
                      fit: StackFit.expand,
                      children: [
                        CoverImage(_photos.first, cacheWidth: 600),
                        Positioned(
                          right: u(c, 12),
                          bottom: u(c, 12),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: u(c, 14), vertical: u(c, 6)),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text('${_photos.length}',
                                style: ts(c, 20, color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: u(c, 20)),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(tr('Фотографии'), textAlign: TextAlign.center, style: ts(c, 25)),
                SizedBox(height: u(c, 8)),
                Text(
                  _photos.isEmpty
                      ? trf('Добавьте от 1 до {max}', {'max': AppConfig.maxPhotos})
                      : trf('Добавлено {count} из {max}',
                          {'count': _photos.length, 'max': AppConfig.maxPhotos}),
                  textAlign: TextAlign.center,
                  style: ts(c, 21, color: AppColors.gray),
                ),
                SizedBox(height: u(c, 14)),
                GestureDetector(
                  onTap: _addPhotos,
                  child: Container(
                    width: u(c, 52),
                    height: u(c, 52),
                    decoration: BoxDecoration(color: AppColors.green, shape: BoxShape.circle),
                    child: Icon(Icons.add_rounded, color: Colors.white, size: u(c, 36)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label, String? value, VoidCallback onTap) {
    final c = context;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: u(c, 92),
          padding: EdgeInsets.only(left: u(c, 14), right: u(c, 16)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
          child: Row(
            children: [
              IconCircle(icon, size: 56, iconSize: 30),
              SizedBox(width: u(c, 14)),
              Expanded(
                child: Text(
                  tr(value ?? label),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ts(c, 21),
                ),
              ),
              Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.green, size: u(c, 36)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context;
    final editing = widget.existing != null;
    final head = tr(editing
        ? (_isTrip ? 'Редактировать поездку' : 'Редактировать план')
        : (_isTrip ? 'Новая поездка' : 'Новый план'));
    final gap = SizedBox(width: u(c, 14));

    final typeChip = _chip(Icons.business_center_outlined, 'Тип поездки', _type, _pickType);
    final peopleChip = _chip(Icons.person_add_alt_outlined, 'Количество человек',
        _people == null ? null : fmtPeople(_people!), _pickPeople);
    final transportChip =
    _chip(Icons.directions_car_outlined, 'Транспорт', _transport, _pickTransport);
    final moneyChip = _chip(Icons.attach_money_rounded, _isTrip ? 'Расходы' : 'Бюджет',
        _budget == null ? null : fmtMoney(_budget!), _pickBudget);
    final lodgingChip =
    _chip(Icons.bed_outlined, 'Место проживания', _lodging, _pickLodging);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            PageHeader(title: head, back: true),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(u(c, 46), 0, u(c, 50), u(c, 24)),
                children: [
                  _photoCard(),
                  FormCard(
                    icon: Icons.create_outlined,
                    label: 'Название',
                    child: TextField(
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      style: ts(c, 21),
                      maxLines: 2,
                      minLines: 1,
                      decoration:
                      _fieldDeco(_isTrip ? 'Напишите название поездки' : 'Напишите название плана'),
                    ),
                  ),
                  FormCard(
                    icon: Icons.location_on_outlined,
                    label: 'Страна, город',
                    chevron: true,
                    onTap: _pickPlace,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sub(_place?.label, 'Добавьте место'),
                        if (_place?.coordsSub != null)
                          Text(_place!.coordsSub!,
                              style: ts(c, 18, color: AppColors.gray, weight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  FormCard(
                    icon: Icons.event_note_outlined,
                    label: 'Дата',
                    chevron: true,
                    onTap: _pickDate,
                    child: _sub(
                      _start == null
                          ? null
                          : (_end == null || _end == _start
                          ? fmtDate(_start!)
                          : '${fmtDate(_start!)} – ${fmtDate(_end!)}'),
                      _isTrip ? 'Выберите дату' : 'Выберите дату (необязательно)',
                    ),
                  ),
                  if (!_isTrip && _start != null)
                    Padding(
                      padding: EdgeInsets.only(left: u(c, 30), bottom: u(c, 14)),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _start = null;
                            _end = null;
                          }),
                          child: Text(tr('Сбросить дату'),
                              style: ts(c, 20, color: AppColors.green)),
                        ),
                      ),
                    ),
                  FormCard(
                    icon: Icons.mode_comment_outlined,
                    label: 'Описание',
                    minHeight: 221,
                    topAlign: true,
                    child: TextField(
                      controller: _desc,
                      textCapitalization: TextCapitalization.sentences,
                      style: ts(c, 21, weight: FontWeight.w600),
                      minLines: 4,
                      maxLines: 12,
                      decoration: _fieldDeco(
                          _isTrip ? 'Напишите ваши впечатления' : 'Добавьте свои цели и желания'),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(u(c, 46), u(c, 14), 0, u(c, 14)),
                    child: Text(tr('Дополнительно'), style: ts(c, 28, color: AppColors.green)),
                  ),
                  Row(children: [
                    _isTrip ? typeChip : peopleChip,
                    gap,
                    transportChip,
                  ]),
                  SizedBox(height: u(c, 14)),
                  Row(children: [moneyChip, gap, lodgingChip]),
                  if (_moreOpen) ...[
                    SizedBox(height: u(c, 14)),
                    Row(children: [
                      _isTrip ? peopleChip : typeChip,
                      gap,
                      const Expanded(child: SizedBox()),
                    ]),
                  ],
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _moreOpen = !_moreOpen),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(u(c, 30), u(c, 4), 0, u(c, 4)),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Icon(
                          _moreOpen
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: AppColors.green,
                          size: u(c, 52),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                u(c, 50),
                u(c, 10),
                u(c, 50),
                math.max(u(c, 30), MediaQuery.viewPaddingOf(c).bottom),
              ),
              child: BigButton(text: 'Сохранить', onTap: _save),
            ),
          ],
        ),
      ),
    );
  }
}
