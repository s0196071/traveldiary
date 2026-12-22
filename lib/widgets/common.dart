import 'dart:io';
import '../services/share_service.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../models.dart';
import '../screens/detail_screen.dart';
import '../screens/form_screen.dart';
import '../services/pdf_service.dart';
import '../services/sync_service.dart';
import '../store.dart';
import '../theme.dart';

// ───────────────────────── базовые элементы ─────────────────────────

BoxDecoration cardDeco(BuildContext c, [double radius = 50]) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(u(c, radius)),
    );

class IconCircle extends StatelessWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  const IconCircle(this.icon, {super.key, this.size = 52, this.iconSize = 28});

  @override
  Widget build(BuildContext context) => Container(
        width: u(context, size),
        height: u(context, size),
        decoration: BoxDecoration(color: AppColors.greenLight, shape: BoxShape.circle),
        child: Icon(icon, color: AppColors.green, size: u(context, iconSize)),
      );
}

class PageHeader extends StatelessWidget {
  final String title;
  final bool back;
  final VoidCallback? onBack;
  const PageHeader({super.key, required this.title, this.back = false, this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(u(context, 18), u(context, 50), u(context, 30), u(context, 30)),
      child: Row(
        children: [
          if (back)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onBack ?? () => Navigator.of(context).maybePop(),
              child: Padding(
                padding: EdgeInsets.all(u(context, 8)),
                child: Icon(Icons.chevron_left_rounded,
                    color: AppColors.green, size: u(context, 44)),
              ),
            )
          else
            SizedBox(width: u(context, 60)),
          SizedBox(width: u(context, 14)),
          Expanded(
            child: Text(
              tr(title),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(context, 40, color: AppColors.green, weight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class CoverImage extends StatelessWidget {
  final String? path;
  final int? cacheWidth;
  const CoverImage(this.path, {super.key, this.cacheWidth});

  Widget _placeholder(BuildContext c) => Container(
        color: AppColors.greenLight,
        alignment: Alignment.center,
        child: Icon(Icons.landscape_outlined, color: AppColors.green, size: u(c, 80)),
      );

  @override
  Widget build(BuildContext context) {
    if (path == null) return _placeholder(context);
    return Image.file(
      File(path!),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: cacheWidth ?? 900,
      errorBuilder: (_, __, ___) => _placeholder(context),
    );
  }
}

class AvatarCircle extends StatelessWidget {
  final String? path;
  final double size;
  const AvatarCircle({super.key, this.path, this.size = 130});

  @override
  Widget build(BuildContext context) {
    final s = u(context, size);
    final fallback = Container(
      color: AppColors.greenLight,
      alignment: Alignment.center,
      child: Icon(Icons.person_rounded, color: AppColors.green, size: s * 0.6),
    );
    return ClipOval(
      child: SizedBox(
        width: s,
        height: s,
        child: path == null
            ? fallback
            : Image.file(File(path!),
                fit: BoxFit.cover,
                cacheWidth: 400,
                errorBuilder: (_, __, ___) => fallback),
      ),
    );
  }
}

class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double strokeWidth;
  final double dash;
  final double gap;
  DashedBorderPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
    required this.dash,
    required this.gap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(strokeWidth / 2, strokeWidth / 2, size.width - strokeWidth,
          size.height - strokeWidth),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final m in path.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, math.min(d + dash, m.length)), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant DashedBorderPainter old) =>
      old.color != color || old.radius != radius || old.strokeWidth != strokeWidth;
}

class SegmentedSwitch extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  final List<String> labels;
  const SegmentedSwitch({
    super.key,
    required this.index,
    required this.onChanged,
    this.labels = const ['Поездки', 'Планы'],
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: u(context, 74),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: Container(
                    color: index == i ? AppColors.green : Colors.white,
                    alignment: Alignment.center,
                    child: Text(
                      tr(labels[i]),
                      style: ts(context, 26, color: index == i ? Colors.white : AppColors.text),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class BigButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  const BigButton({super.key, required this.text, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Material(
        color: AppColors.green,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            height: u(context, 74),
            alignment: Alignment.center,
            child: Text(tr(text), style: ts(context, 27, color: Colors.white)),
          ),
        ),
      ),
    );
  }
}

class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: SyncService.instance.loading,
        builder: (context, loading, _) => Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: u(context, 200)),
            child: loading
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: u(context, 44),
                        height: u(context, 44),
                        child: CircularProgressIndicator(
                            strokeWidth: 3.5, color: AppColors.green),
                      ),
                      SizedBox(height: u(context, 22)),
                      Text(
                        tr('Загружаем\nваши записи…'),
                        textAlign: TextAlign.center,
                        style: ts(context, 24, color: AppColors.gray),
                      ),
                    ],
                  )
                : Text(
                    tr('Нет добавленных\nзаписей'),
                    textAlign: TextAlign.center,
                    style: ts(context, 24, color: AppColors.gray),
                  ),
          ),
        ),
      );
}

/// Небольшая надпись над списком, пока записи загружаются с сервера.
class SyncBanner extends StatelessWidget {
  final bool show;
  const SyncBanner({super.key, this.show = true});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: SyncService.instance.loading,
        builder: (context, loading, _) {
          if (!loading || !show) return const SizedBox.shrink();
          return Padding(
            padding: EdgeInsets.only(left: u(context, 100), bottom: u(context, 12)),
            child: Row(
              children: [
                SizedBox(
                  width: u(context, 26),
                  height: u(context, 26),
                  child: CircularProgressIndicator(
                      strokeWidth: 3, color: AppColors.green),
                ),
                SizedBox(width: u(context, 14)),
                Text(tr('Загружаем ваши записи…'),
                    style: ts(context, 21, color: AppColors.green, weight: FontWeight.w600)),
              ],
            ),
          );
        },
      );
}

/// Подписанное «поле-пилюля» (Настройки).
class LabeledPill extends StatelessWidget {
  final String label;
  final Widget child;
  final VoidCallback? onTap;
  const LabeledPill({super.key, required this.label, required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: u(context, 30)),
          child: Text(tr(label), style: ts(context, 21, color: AppColors.green)),
        ),
        SizedBox(height: u(context, 4)),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: u(context, 56),
            padding: EdgeInsets.symmetric(horizontal: u(context, 30)),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: AppColors.greenLight,
              borderRadius: BorderRadius.circular(999),
            ),
            child: child,
          ),
        ),
        SizedBox(height: u(context, 14)),
      ],
    );
  }
}

/// Белая карточка формы: иконка, заголовок, содержимое.
class FormCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final bool chevron;
  final double minHeight;
  final bool topAlign;
  const FormCard({
    super.key,
    required this.icon,
    required this.label,
    required this.child,
    this.onTap,
    this.chevron = false,
    this.minHeight = 110,
    this.topAlign = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: u(context, 14)),
        constraints: BoxConstraints(minHeight: u(context, minHeight)),
        padding: EdgeInsets.fromLTRB(u(context, 24), u(context, 18), u(context, 24), u(context, 18)),
        decoration: cardDeco(context),
        child: Row(
          crossAxisAlignment: topAlign ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            IconCircle(icon, size: 68, iconSize: 36),
            SizedBox(width: u(context, 26)),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(label), style: ts(context, 25)),
                  SizedBox(height: u(context, 6)),
                  child,
                ],
              ),
            ),
            if (chevron)
              Icon(Icons.arrow_forward_ios_rounded, color: AppColors.green, size: u(context, 30)),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── карточка записи в списке ─────────────────────────

class InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? sub;
  final bool muted;
  final bool fit;
  final Widget? trailing;
  const InfoRow({
    super.key,
    required this.icon,
    required this.text,
    this.sub,
    this.muted = false,
    this.fit = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconCircle(icon, size: 38, iconSize: 22),
        SizedBox(width: u(context, 12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (fit)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    text,
                    maxLines: 1,
                    softWrap: false,
                    style: ts(context, 21, color: muted ? AppColors.gray : AppColors.text),
                  ),
                )
              else
                Text(
                  text,
                  maxLines: sub != null ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: ts(context, 21, color: muted ? AppColors.gray : AppColors.text),
                ),
              if (sub != null)
                Text(
                  sub!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(context, 19, color: AppColors.gray, weight: FontWeight.w600),
                ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class EntryCard extends StatelessWidget {
  final Entry entry;

  /// Сердечко у избранных записей. В списке «Избранное» оно не нужно:
  /// и так понятно, что все записи там избранные.
  final bool showHeart;
  const EntryCard({super.key, required this.entry, this.showHeart = true});

  /// Отступ текста от фото (в «пикселях макета»). Меньше число — текст левее.
  /// Вправо двигать почти некуда: дата упирается в край карточки.
  static const double _textLeft = 20;

  /// Текст сам выравнивается по центру карточки по вертикали.
  /// Эти два числа — дополнительные отступы сверху и снизу (в «пикселях макета»):
  /// чем больше _textTop, тем ниже текст; чем больше _textBottom, тем выше.
  static const double _textTop = 6;
  static const double _textBottom = 6;

  @override
  Widget build(BuildContext context) {
    final imgW = u(context, 312);
    final radius = u(context, 56);
    return GestureDetector(
      onTap: () => Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(builder: (_) => DetailScreen(entryId: entry.id)),
      ),
      child: Container(
        margin: EdgeInsets.only(bottom: u(context, 18)),
        constraints: BoxConstraints(minHeight: u(context, 258)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: imgW,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CoverImage(entry.photos.isEmpty ? null : entry.photos.first),
                    if (showHeart && entry.favorite && !entry.archived)
                      Positioned(
                        left: u(context, 18),
                        top: u(context, 18),
                        child: Container(
                          width: u(context, 52),
                          height: u(context, 52),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.favorite_rounded,
                              color: AppColors.green, size: u(context, 32)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // Текст выравнивается по центру карточки по вертикали.
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: u(context, 258)),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(imgW + u(context, _textLeft),
                      u(context, _textTop), u(context, 8), u(context, _textBottom)),
                  child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          entry.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(context, 25, height: 1.2),
                        ),
                      ),
                      EntryMenu(entry: entry),
                    ],
                  ),
                  SizedBox(height: u(context, 8)),
                  InfoRow(
                    icon: Icons.location_on_outlined,
                    text: entry.place?.label ?? tr('Место не выбрано'),
                    sub: entry.place?.coordsSub,
                    muted: entry.place == null,
                  ),
                  SizedBox(height: u(context, 10)),
                  InfoRow(
                    icon: Icons.event_note_outlined,
                    text: entry.dateLabel ?? tr('Дата не выбрана'),
                    sub: entry.dateLabel == null ? null : entry.daysLabel,
                    muted: entry.dateLabel == null,
                    fit: true,
                  ),
                  SizedBox(height: u(context, 10)),
                  InfoRow(
                    icon: Icons.business_center_outlined,
                    text: entry.type ?? tr('Тип не указан'),
                    muted: entry.type == null,
                    trailing: Padding(
                      padding: EdgeInsets.only(right: u(context, 14)),
                      child: Icon(Icons.arrow_forward_ios_rounded,
                          color: AppColors.green, size: u(context, 28)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
          ],
        ),
      ),
    );
  }
}

class EntryMenu extends StatelessWidget {
  final Entry entry;
  const EntryMenu({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(u(context, 30))),
      // Размер кнопки задаём через child: параметр constraints у PopupMenuButton
      // ограничивает само выпадающее меню, а не кнопку.
      child: SizedBox(
        width: u(context, 48),
        height: u(context, 48),
        child: Icon(Icons.more_vert, color: AppColors.text, size: u(context, 36)),
      ),
      itemBuilder: (ctx) => [
        // У записи в архиве только два действия: вернуть и удалить.
        if (!entry.archived) ...[
          PopupMenuItem(
            value: 'edit',
            child: Text(tr('Редактировать'), style: ts(ctx, 22, weight: FontWeight.w600)),
          ),
          PopupMenuItem(
            value: 'share',
            child: Text(tr('Поделиться'), style: ts(ctx, 22, weight: FontWeight.w600)),
          ),
          PopupMenuItem(
            value: 'pdf',
            child: Text(tr('Экспорт в PDF'), style: ts(ctx, 22, weight: FontWeight.w600)),
          ),
          PopupMenuItem(
            value: 'fav',
            child: Text(tr(entry.favorite ? 'Убрать из избранного' : 'В избранное'),
                style: ts(ctx, 22, weight: FontWeight.w600)),
          ),
        ],
        PopupMenuItem(
          value: 'arch',
          child: Text(tr(entry.archived ? 'Вернуть из архива' : 'В архив'),
              style: ts(ctx, 22, weight: FontWeight.w600)),
        ),
        PopupMenuItem(
          value: 'del',
          child: Text(tr('Удалить'), style: ts(ctx, 22, color: Colors.red, weight: FontWeight.w600)),
        ),
      ],
      // Действие выполняем после того, как меню закрылось, —
      // навигатор и сообщения берём заранее, чтобы не зависеть от состояния карточки.
      onSelected: (v) {
        final nav = Navigator.of(context, rootNavigator: true);
        final messenger = ScaffoldMessenger.of(context);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handle(v, nav, messenger);
        });
      },
    );
  }

  void _toast(ScaffoldMessengerState m, String text, {VoidCallback? undo}) {
    m
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text, style: const TextStyle(color: Colors.white)),
        duration: const Duration(seconds: 3),
        action: undo == null
            ? null
            : SnackBarAction(label: tr('Отмена'), textColor: AppColors.greenLight, onPressed: undo),
      ));
  }

  Future<void> _handle(String v, NavigatorState nav, ScaffoldMessengerState messenger) async {
    final store = AppStore.instance;
    switch (v) {
      case 'edit':
        nav.push(MaterialPageRoute(
            builder: (_) => FormScreen(kind: entry.kind, existing: entry)));
        break;
      case 'share':
        try {
          _toast(messenger, tr('Готовим ссылку…'));
          final result = await ShareService.share(entry);
          if (result == ShareResult.guest) {
            _toast(messenger,
                tr('Войдите в аккаунт, чтобы получить ссылку. Отправлен текст записи.'));
          } else if (result == ShareResult.fallback) {
            _toast(messenger, tr('Не удалось создать ссылку. Отправлен текст записи.'));
          } else {
            messenger.hideCurrentSnackBar();
          }
        } catch (e) {
          _toast(messenger, tr('Не удалось поделиться записью'));
        }
        break;
      case 'pdf':
        try {
          await PdfService.export(entry);
        } catch (e) {
          _toast(messenger, tr('Не удалось создать PDF'));
        }
        break;
      case 'fav':
        store.toggleFavorite(entry);
        _toast(
          messenger,
          tr(entry.favorite ? 'Добавлено в избранное' : 'Убрано из избранного'),
          undo: () => store.toggleFavorite(entry),
        );
        break;
      case 'arch':
        store.toggleArchive(entry);
        _toast(
          messenger,
          tr(entry.archived
              ? 'Перемещено в архив (Фильтр → Архив)'
              : 'Возвращено из архива'),
          undo: () => store.toggleArchive(entry),
        );
        break;
      case 'del':
        final ok = await showDialog<bool>(
          context: nav.context,
          useRootNavigator: true,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(u(ctx, 40))),
            title: Text(tr('Удалить запись?'), style: ts(ctx, 28)),
            content: Text(trf('«{title}» будет удалена без возможности восстановления.', {'title': entry.title}),
                style: ts(ctx, 22, weight: FontWeight.w500)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(tr('Отмена'), style: ts(ctx, 22, color: AppColors.gray)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(tr('Удалить'), style: ts(ctx, 22, color: Colors.red)),
              ),
            ],
          ),
        );
        if (ok == true) {
          store.delete(entry);
          _toast(messenger, tr('Запись удалена'));
        }
        break;
    }
  }
}

// ───────────────────────── окна выбора ─────────────────────────

class PickResult<T> {
  final T? value;
  const PickResult(this.value);
}

RoundedRectangleBorder _sheetShape(BuildContext c) => RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(u(c, 56))),
    );

/// Список вариантов. null = закрыли окно; PickResult(null) = «Сбросить».
Future<PickResult<String>?> pickOption(
  BuildContext context, {
  required String title,
  required List<String> options,
  String? current,
  bool allowReset = true,
}) {
  return showModalBottomSheet<PickResult<String>>(
    context: context,
    backgroundColor: Colors.white,
    shape: _sheetShape(context),
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(u(ctx, 40), u(ctx, 36), u(ctx, 40), u(ctx, 20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr(title), style: ts(ctx, 30, color: AppColors.green)),
            SizedBox(height: u(ctx, 10)),
            for (final o in options)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr(o), style: ts(ctx, 24)),
                trailing: o == current
                    ? Icon(Icons.check_rounded, color: AppColors.green, size: u(ctx, 40))
                    : null,
                onTap: () => Navigator.pop(ctx, PickResult<String>(o)),
              ),
            if (allowReset && current != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr('Сбросить'), style: ts(ctx, 24, color: AppColors.gray)),
                onTap: () => Navigator.pop(ctx, const PickResult<String>(null)),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Откуда взять фото.
enum PhotoSource { camera, gallery }

/// Окно «Сделать фото / Выбрать из галереи». null — закрыли окно.
Future<PhotoSource?> pickPhotoSource(BuildContext context) {
  return showModalBottomSheet<PhotoSource>(
    context: context,
    backgroundColor: Colors.white,
    shape: _sheetShape(context),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(u(ctx, 40), u(ctx, 36), u(ctx, 40), u(ctx, 20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Добавить фото'), style: ts(ctx, 30, color: AppColors.green)),
            SizedBox(height: u(ctx, 10)),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.photo_camera_outlined, color: AppColors.green, size: u(ctx, 44)),
              title: Text(tr('Сделать фото'), style: ts(ctx, 24)),
              onTap: () => Navigator.pop(ctx, PhotoSource.camera),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.photo_library_outlined, color: AppColors.green, size: u(ctx, 44)),
              title: Text(tr('Выбрать из галереи'), style: ts(ctx, 24)),
              onTap: () => Navigator.pop(ctx, PhotoSource.gallery),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Ввод числа (бюджет, количество человек).
Future<PickResult<int>?> pickNumber(
  BuildContext context, {
  required String title,
  int? current,
  String? suffix,
  int min = 0,
}) {
  final ctrl = TextEditingController(text: current?.toString() ?? '');
  return showDialog<PickResult<int>>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(u(ctx, 44))),
      title: Text(tr(title), style: ts(ctx, 28)),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(9),
        ],
        style: ts(ctx, 24),
        decoration: InputDecoration(
          suffixText: suffix,
          filled: true,
          fillColor: AppColors.greenLight,
          contentPadding: EdgeInsets.symmetric(horizontal: u(ctx, 30), vertical: u(ctx, 18)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(tr('Отмена'), style: ts(ctx, 22, color: AppColors.gray)),
        ),
        if (current != null)
          TextButton(
            onPressed: () => Navigator.pop(ctx, const PickResult<int>(null)),
            child: Text(tr('Сбросить'), style: ts(ctx, 22, color: AppColors.gray)),
          ),
        TextButton(
          onPressed: () {
            final v = int.tryParse(ctrl.text.trim());
            if (v == null || v < min) {
              Navigator.pop(ctx);
            } else {
              Navigator.pop(ctx, PickResult<int>(v));
            }
          },
          child: Text(tr('Готово'), style: ts(ctx, 22, color: AppColors.green)),
        ),
      ],
    ),
  );
}

void showSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(tr(text), style: const TextStyle(color: Colors.white))));
}
