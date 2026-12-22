import 'l10n.dart';

enum EntryKind { trip, plan }

const kTripTypes = ['Отдых', 'Работа', 'Учёба', 'Семья и друзья', 'Другое'];
const kTransports = ['Самолёт', 'Поезд', 'Автомобиль', 'Автобус', 'Паром', 'Другое'];
const kLodgings = ['Отель', 'Апартаменты', 'Хостел', 'Дом друзей', 'Кемпинг', 'Другое'];
const kGenders = ['Женский', 'Мужской', 'Не указан'];

String fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

String plural(int n, String one, String few, String many) {
  final m10 = n % 10, m100 = n % 100;
  if (m10 == 1 && m100 != 11) return one;
  if (m10 >= 2 && m10 <= 4 && (m100 < 10 || m100 >= 20)) return few;
  return many;
}

String fmtMoney(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return '$b₽';
}

String fmtPeople(int n) => LocaleStore.instance.isEnglish
    ? '$n ${n == 1 ? 'person' : 'people'}'
    : '$n ${plural(n, 'человек', 'человека', 'человек')}';

class Place {
  final String? country;
  final String? city;
  final double lat;
  final double lng;
  final String? full;

  const Place({this.country, this.city, required this.lat, required this.lng, this.full});

  String get coords => '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';

  bool get hasName =>
      (city?.trim().isNotEmpty ?? false) || (country?.trim().isNotEmpty ?? false);

  /// «Город, Страна», а если названия нет — координаты.
  String get label {
    final parts = [city, country].where((e) => e != null && e.trim().isNotEmpty).cast<String>();
    if (parts.isNotEmpty) return parts.join(', ');
    return coords;
  }

  /// Координаты показываем отдельной строкой, только если есть название.
  String? get coordsSub => hasName ? coords : null;
}

class Entry {
  String id;
  EntryKind kind;
  String title;
  String? country;
  String? city;
  double? lat;
  double? lng;
  DateTime? start;
  DateTime? end;
  String description;
  List<String> photos;
  String? type;
  int? budget;
  int? people;
  String? transport;
  String? lodging;
  bool favorite;
  bool archived;
  DateTime createdAt;

  /// Время последнего изменения (для синхронизации) и пометка «удалена».
  DateTime updatedAt;
  bool deleted;

  Entry({
    required this.id,
    required this.kind,
    required this.title,
    this.country,
    this.city,
    this.lat,
    this.lng,
    this.start,
    this.end,
    this.description = '',
    List<String>? photos,
    this.type,
    this.budget,
    this.people,
    this.transport,
    this.lodging,
    this.favorite = false,
    this.archived = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.deleted = false,
  })  : photos = photos ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? createdAt ?? DateTime.now();

  Place? get place => lat == null || lng == null
      ? null
      : Place(country: country, city: city, lat: lat!, lng: lng!);

  String get placeLabel {
    final p = place;
    if (p != null) return p.label;
    return tr('Место не выбрано');
  }

  String? get dateLabel {
    if (start == null) return null;
    if (end == null || _sameDay(start!, end!)) return fmtDate(start!);
    return '${fmtDate(start!)}-${fmtDate(end!)}';
  }

  /// Количество дней = разница между датами (как в макете: 01.08–08.08 → 7 дней).
  int? get days {
    if (start == null) return null;
    if (end == null) return 1;
    final a = DateTime.utc(start!.year, start!.month, start!.day);
    final b = DateTime.utc(end!.year, end!.month, end!.day);
    final d = b.difference(a).inDays;
    return d <= 0 ? 1 : d;
  }

  String? get daysLabel {
    final d = days;
    if (d == null) return null;
    return LocaleStore.instance.isEnglish
        ? '$d ${d == 1 ? 'day' : 'days'}'
        : '$d ${plural(d, 'день', 'дня', 'дней')}';
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'title': title,
        'country': country,
        'city': city,
        'lat': lat,
        'lng': lng,
        'start': start?.toIso8601String(),
        'end': end?.toIso8601String(),
        'description': description,
        'photos': photos,
        'type': type,
        'budget': budget,
        'people': people,
        'transport': transport,
        'lodging': lodging,
        'favorite': favorite,
        'archived': archived,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.millisecondsSinceEpoch,
        'deleted': deleted,
      };

  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
        id: j['id'] as String,
        kind: j['kind'] == 'plan' ? EntryKind.plan : EntryKind.trip,
        title: (j['title'] as String?) ?? '',
        country: j['country'] as String?,
        city: j['city'] as String?,
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        start: j['start'] == null ? null : DateTime.tryParse(j['start'] as String),
        end: j['end'] == null ? null : DateTime.tryParse(j['end'] as String),
        description: (j['description'] as String?) ?? '',
        photos: ((j['photos'] as List?) ?? []).map((e) => e.toString()).toList(),
        type: j['type'] as String?,
        budget: (j['budget'] as num?)?.toInt(),
        people: (j['people'] as num?)?.toInt(),
        transport: j['transport'] as String?,
        lodging: j['lodging'] as String?,
        favorite: (j['favorite'] as bool?) ?? false,
        archived: (j['archived'] as bool?) ?? false,
        createdAt: DateTime.tryParse((j['createdAt'] as String?) ?? '') ?? DateTime.now(),
        updatedAt: j['updatedAt'] is num
            ? DateTime.fromMillisecondsSinceEpoch((j['updatedAt'] as num).toInt())
            : null,
        deleted: (j['deleted'] as bool?) ?? false,
      );
}

class Profile {
  String name;
  String surname;
  String gender;
  String email;
  String home;
  String? avatar;

  Profile({
    this.name = '',
    this.surname = '',
    this.gender = '',
    this.email = '',
    this.home = '',
    this.avatar,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'surname': surname,
        'gender': gender,
        'email': email,
        'home': home,
        'avatar': avatar,
      };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        name: (j['name'] as String?) ?? '',
        surname: (j['surname'] as String?) ?? '',
        gender: (j['gender'] as String?) ?? '',
        email: (j['email'] as String?) ?? '',
        home: (j['home'] as String?) ?? '',
        avatar: j['avatar'] as String?,
      );
}
