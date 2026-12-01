import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:yandex_mapkit/yandex_mapkit.dart';

import '../models.dart';

/// Геокодинг: сначала поиск Яндекс MapKit, а если он ничего не вернул
/// (нет доступа у ключа, ошибка сети и т.п.) — запасной вариант OpenStreetMap Nominatim.
/// Причины сбоев Яндекса выводятся в консоль (ищите «GeoService»).
class GeoService {
  static const _ua = 'TravelDiary/1.0 (Flutter app)';
  static const _timeout = Duration(seconds: 10);

  // ───────────── публичные методы ─────────────

  /// Страна и город по точке на карте.
  static Future<Place?> reverse(Point p) async {
    final y = await _yandexReverse(p);
    if (y != null && y.hasName) return y;
    final n = await _nominatimReverse(p.latitude, p.longitude);
    return n ?? y;
  }

  /// Поиск места по тексту (город, адрес, достопримечательность).
  static Future<List<Place>> search(String query) async {
    final y = await _yandexSearch(query);
    if (y.isNotEmpty) return y;
    return _nominatimSearch(query);
  }

  // ───────────── Яндекс ─────────────

  static Future<Place?> _yandexReverse(Point p) async {
    try {
      final call = YandexSearch.searchByPoint(
        point: p,
        zoom: 10,
        searchOptions: const SearchOptions(
          searchType: SearchType.geo,
          geometry: false,
        ),
      );
      final r = await _result(call);
      final items = r.items;
      if (items == null || items.isEmpty) return null;
      return _fromItem(items.first, fallback: p);
    } catch (e) {
      debugPrint('GeoService yandex reverse error: $e');
      return null;
    }
  }

  static Future<List<Place>> _yandexSearch(String query) async {
    try {
      final call = YandexSearch.searchByText(
        searchText: query,
        geometry: Geometry.fromBoundingBox(
          const BoundingBox(
            southWest: Point(latitude: -85, longitude: -179),
            northEast: Point(latitude: 85, longitude: 179),
          ),
        ),
        searchOptions: const SearchOptions(
          searchType: SearchType.geo,
          resultPageSize: 6,
        ),
      );
      final r = await _result(call);
      final out = <Place>[];
      for (final it in r.items ?? const <SearchItem>[]) {
        final pl = _fromItem(it);
        if (pl != null) out.add(pl);
      }
      return out;
    } catch (e) {
      debugPrint('GeoService yandex search error: $e');
      return [];
    }
  }

  /// В разных версиях yandex_mapkit поиск возвращает пару (сессия, Future<результат>)
  /// напрямую или внутри Future — обрабатываем оба случая.
  static Future<SearchSessionResult> _result(dynamic call) async {
    final dynamic rec = await call;
    final dynamic res = await rec.$2;
    try {
      await rec.$1.close();
    } catch (_) {}
    try {
      final err = (res as dynamic).error;
      if (err != null) debugPrint('GeoService yandex result error: $err');
    } catch (_) {}
    return res as SearchSessionResult;
  }

  static Place? _fromItem(SearchItem item, {Point? fallback}) {
    final meta = item.toponymMetadata;
    final comps = meta?.address.addressComponents ?? const <SearchComponentKind, String>{};

    final country = comps[SearchComponentKind.country];
    final city = comps[SearchComponentKind.locality] ??
        comps[SearchComponentKind.province] ??
        comps[SearchComponentKind.area] ??
        comps[SearchComponentKind.region] ??
        (item.name.trim().isNotEmpty ? item.name.trim() : null);

    Point? pt = meta?.balloonPoint;
    if (pt == null) {
      for (final g in item.geometry) {
        if (g.point != null) {
          pt = g.point;
          break;
        }
      }
    }
    pt ??= fallback;
    if (pt == null) return null;
    if (country == null && city == null) return null;

    return Place(
      country: country,
      city: city,
      lat: pt.latitude,
      lng: pt.longitude,
      full: meta?.address.formattedAddress,
    );
  }

  // ───────────── OpenStreetMap Nominatim (запасной) ─────────────

  static Future<Place?> _nominatimReverse(double lat, double lng) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': lat.toString(),
        'lon': lng.toString(),
        'zoom': '10',
        'addressdetails': '1',
        'accept-language': 'ru',
      });
      final r = await http.get(uri, headers: {'User-Agent': _ua}).timeout(_timeout);
      if (r.statusCode != 200) {
        debugPrint('GeoService nominatim reverse status: ${r.statusCode}');
        return null;
      }
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      if (j is! Map || j['address'] is! Map) return null;
      return _fromAddress(
        Map<String, dynamic>.from(j['address'] as Map),
        lat,
        lng,
        full: j['display_name'] as String?,
        name: j['name'] as String?,
      );
    } catch (e) {
      debugPrint('GeoService nominatim reverse error: $e');
      return null;
    }
  }

  static Future<List<Place>> _nominatimSearch(String query) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'format': 'jsonv2',
        'q': query,
        'limit': '6',
        'addressdetails': '1',
        'accept-language': 'ru',
      });
      final r = await http.get(uri, headers: {'User-Agent': _ua}).timeout(_timeout);
      if (r.statusCode != 200) {
        debugPrint('GeoService nominatim search status: ${r.statusCode}');
        return [];
      }
      final list = jsonDecode(utf8.decode(r.bodyBytes));
      if (list is! List) return [];
      final res = <Place>[];
      for (final item in list) {
        if (item is! Map) continue;
        final lat = double.tryParse('${item['lat']}');
        final lon = double.tryParse('${item['lon']}');
        if (lat == null || lon == null) continue;
        final addr = item['address'] is Map
            ? Map<String, dynamic>.from(item['address'] as Map)
            : <String, dynamic>{};
        final p = _fromAddress(
          addr,
          lat,
          lon,
          full: item['display_name'] as String?,
          name: item['name'] as String?,
        );
        if (p != null) res.add(p);
      }
      return res;
    } catch (e) {
      debugPrint('GeoService nominatim search error: $e');
      return [];
    }
  }

  static Place? _fromAddress(
    Map<String, dynamic> a,
    double lat,
    double lng, {
    String? full,
    String? name,
  }) {
    String? pick(List<String> keys) {
      for (final k in keys) {
        final v = a[k];
        if (v is String && v.trim().isNotEmpty) return v.trim();
      }
      return null;
    }

    final country = pick(['country']);
    final city = pick([
          'city',
          'town',
          'village',
          'hamlet',
          'municipality',
          'city_district',
          'county',
          'state_district',
          'state',
          'region',
        ]) ??
        (name != null && name.trim().isNotEmpty && name != country ? name.trim() : null);
    if (country == null && city == null) return null;
    return Place(country: country, city: city, lat: lat, lng: lng, full: full);
  }
}
