import 'package:flutter/material.dart';
import 'package:yandex_mapkit/yandex_mapkit.dart';

import '../l10n.dart';
import '../models.dart';
import '../services/geo_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Яндекс Карты: тап по карте или поиск → страна и город подставляются автоматически.
class MapPickerScreen extends StatefulWidget {
  final Place? initial;
  const MapPickerScreen({super.key, this.initial});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final _search = TextEditingController();
  YandexMapController? _map;
  Point? _point;
  Place? _place;
  bool _loading = false;
  bool _searching = false;
  List<Place> _results = [];
  int _req = 0;

  static const _moscow = Point(latitude: 55.7558, longitude: 37.6173);

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    if (i != null) {
      _point = Point(latitude: i.lat, longitude: i.lng);
      _place = i;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _moveTo(Point p, double zoom, {bool animate = true}) async {
    await _map?.moveCamera(
      CameraUpdate.newCameraPosition(CameraPosition(target: p, zoom: zoom)),
      animation: animate
          ? const MapAnimation(type: MapAnimationType.smooth, duration: 0.5)
          : null,
    );
  }

  Future<void> _select(Point p) async {
    final id = ++_req;
    FocusScope.of(context).unfocus();
    setState(() {
      _point = p;
      _loading = true;
      _results = [];
    });
    final pl = await GeoService.reverse(p);
    if (!mounted || id != _req) return;
    setState(() {
      _place = pl != null
          ? Place(
              country: pl.country,
              city: pl.city,
              lat: p.latitude,
              lng: p.longitude,
              full: pl.full,
            )
          : Place(lat: p.latitude, lng: p.longitude);
      _loading = false;
    });
  }

  Future<void> _doSearch(String q) async {
    q = q.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _searching = true);
    final res = await GeoService.search(q);
    if (!mounted) return;
    setState(() {
      _results = res;
      _searching = false;
    });
    if (res.isEmpty) showSnack(context, 'Ничего не найдено. Проверьте интернет или запрос.');
  }

  void _choose(Place pl) {
    _req++;
    final p = Point(latitude: pl.lat, longitude: pl.lng);
    setState(() {
      _point = p;
      _place = pl;
      _results = [];
      _loading = false;
    });
    _moveTo(p, 10);
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const PageHeader(title: 'Выбор места', back: true),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: u(context, 48)),
              child: Container(
                height: u(context, 64),
                padding: EdgeInsets.only(left: u(context, 26), right: u(context, 8)),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, color: AppColors.gray, size: u(context, 40)),
                    SizedBox(width: u(context, 16)),
                    Expanded(
                      child: TextField(
                        controller: _search,
                        textInputAction: TextInputAction.search,
                        onSubmitted: _doSearch,
                        style: ts(context, 23),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: tr('Найти город или место'),
                          hintStyle: ts(context, 23, color: AppColors.gray),
                        ),
                      ),
                    ),
                    if (_searching)
                      Padding(
                        padding: EdgeInsets.all(u(context, 14)),
                        child: SizedBox(
                          width: u(context, 28),
                          height: u(context, 28),
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: AppColors.green),
                        ),
                      )
                    else
                      IconButton(
                        onPressed: () => _doSearch(_search.text),
                        icon: Icon(Icons.arrow_forward_rounded,
                            color: AppColors.green, size: u(context, 38)),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(height: u(context, 20)),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: u(context, 48)),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(u(context, 50)),
                      child: YandexMap(
                        onMapCreated: (c) async {
                          _map = c;
                          await _moveTo(_point ?? _moscow, _point == null ? 4 : 9,
                              animate: false);
                        },
                        onMapTap: _select,
                        mapObjects: [
                          if (_point != null)
                            PlacemarkMapObject(
                              mapId: const MapObjectId('pin'),
                              point: _point!,
                              opacity: 1,
                              icon: PlacemarkIcon.single(
                                PlacemarkIconStyle(
                                  image: BitmapDescriptor.fromAssetImage('assets/pin.png'),
                                  scale: 0.45,
                                  anchor: const Offset(0.5, 1),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (_results.isNotEmpty)
                      Positioned(
                        top: u(context, 12),
                        left: u(context, 12),
                        right: u(context, 12),
                        child: Material(
                          color: Colors.white,
                          elevation: 4,
                          borderRadius: BorderRadius.circular(u(context, 36)),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxHeight: u(context, 480)),
                            child: ListView(
                              shrinkWrap: true,
                              padding: EdgeInsets.symmetric(vertical: u(context, 10)),
                              children: [
                                for (final r in _results)
                                  ListTile(
                                    leading: Icon(Icons.location_on_outlined,
                                        color: AppColors.green, size: u(context, 40)),
                                    title: Text(r.label,
                                        style: ts(context, 22),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis),
                                    subtitle: r.full == null
                                        ? null
                                        : Text(r.full!,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: ts(context, 18,
                                                color: AppColors.gray,
                                                weight: FontWeight.w500)),
                                    onTap: () => _choose(r),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(u(context, 50), u(context, 20), u(context, 50),
                  bottomPad > u(context, 30) ? bottomPad : u(context, 30)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: u(context, 76),
                    child: Center(
                      child: _loading
                          ? SizedBox(
                              width: u(context, 32),
                              height: u(context, 32),
                              child: CircularProgressIndicator(
                                  strokeWidth: 3, color: AppColors.green),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _place?.label ?? tr('Нажмите на карту, чтобы поставить точку'),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ts(context, 24,
                                      color: _place == null ? AppColors.gray : AppColors.text),
                                ),
                                if (_place?.coordsSub != null)
                                  Text(
                                    _place!.coordsSub!,
                                    style: ts(context, 18,
                                        color: AppColors.gray, weight: FontWeight.w600),
                                  ),
                              ],
                            ),
                    ),
                  ),
                  SizedBox(height: u(context, 12)),
                  BigButton(
                    text: 'Выбрать',
                    onTap: (_place == null || _loading)
                        ? null
                        : () => Navigator.pop(context, _place),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
