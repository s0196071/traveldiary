import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Выбор фото из галереи/камеры и копирование в папку приложения,
/// чтобы фото не пропадали, если их удалят из галереи.
class PhotoService {
  static final _picker = ImagePicker();

  /// Выбирает до [remaining] фотографий. Возвращает пути сохранённых копий.
  static Future<List<String>> pickMany(int remaining) async {
    if (remaining <= 0) return [];
    List<XFile> files;
    if (remaining == 1) {
      final f = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 2200,
      );
      files = f == null ? [] : [f];
    } else {
      files = await _picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 2200,
        limit: remaining,
      );
    }
    final out = <String>[];
    for (final f in files.take(remaining)) {
      out.add(await _copy(f));
    }
    return out;
  }

  /// Делает фото камерой (для записи). Возвращает путь сохранённой копии.
  static Future<String?> takePhoto() async {
    final f = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      maxWidth: 2200,
    );
    if (f == null) return null;
    return _copy(f);
  }

  /// Выбирает одну фотографию (аватар) из галереи.
  static Future<String?> pickOne() async {
    final f = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1200,
    );
    if (f == null) return null;
    return _copy(f);
  }

  /// Делает фото камерой (аватар).
  static Future<String?> takeOne() async {
    final f = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      maxWidth: 1200,
    );
    if (f == null) return null;
    return _copy(f);
  }

  static int _n = 0;

  /// Папка, где приложение хранит копии фотографий.
  static Future<Directory> photosDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final photos = Directory(p.join(dir.path, 'photos'));
    if (!photos.existsSync()) photos.createSync(recursive: true);
    return photos;
  }

  static Future<String> _copy(XFile f) async {
    final photos = await photosDir();
    final ext = p.extension(f.path).isEmpty ? '.jpg' : p.extension(f.path);
    final name = '${DateTime.now().microsecondsSinceEpoch}_${_n++}$ext';
    final dest = p.join(photos.path, name);
    await File(f.path).copy(dest);
    return dest;
  }
}
