import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../l10n.dart';
import '../models.dart';
import '../theme.dart';

/// Выгрузка записи в PDF (с фотографиями). Шрифт Inter встроен в приложение,
/// поэтому русский текст работает без интернета.
class PdfService {
  static Future<void> export(Entry e) async {
    final bytes = await build(e);
    final name = e.title.replaceAll(RegExp(r'[^\wа-яА-ЯёЁ ]'), '').trim();
    await Printing.sharePdf(
        bytes: bytes, filename: '${name.isEmpty ? 'zapis' : name}.pdf');
  }

  static Future<Uint8List> build(Entry e) async {
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    final green = PdfColor.fromInt(AppColors.green.toARGB32());
    final paper = PdfColor.fromInt(AppColors.bg.toARGB32());
    final gray = PdfColor.fromInt(0xFF777777);

    final facts = <MapEntry<String, String>>[
      MapEntry(tr('Место'), e.place?.label ?? tr('не выбрано')),
      if (e.dateLabel != null) MapEntry(tr('Даты'), e.dateLabel!),
      if (e.budget != null) MapEntry(tr('Бюджет'), fmtMoney(e.budget!)),
      if (e.people != null) MapEntry(tr('Количество человек'), fmtPeople(e.people!)),
      if (e.type != null) MapEntry(tr('Тип'), tr(e.type!)),
      if (e.lodging != null) MapEntry(tr('Жильё'), tr(e.lodging!)),
      if (e.transport != null) MapEntry(tr('Транспорт'), tr(e.transport!)),
    ];

    final images = <pw.MemoryImage>[];
    for (final path in e.photos) {
      final f = File(path);
      if (f.existsSync()) images.add(pw.MemoryImage(await f.readAsBytes()));
    }

    final doc = pw.Document(title: e.title);
    doc.addPage(pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        // Фон страницы — цвет выбранного стиля приложения.
        buildBackground: (ctx) => pw.FullPage(
          ignoreMargins: true,
          child: pw.Container(color: paper),
        ),
      ),
      build: (ctx) => [
        pw.Text(e.title,
            style: pw.TextStyle(font: bold, fontSize: 26, color: green)),
        pw.SizedBox(height: 4),
        pw.Text(tr(e.kind == EntryKind.plan ? 'План поездки' : 'Поездка'),
            style: pw.TextStyle(fontSize: 12, color: gray)),
        pw.SizedBox(height: 16),
        for (final f in facts)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.RichText(
              text: pw.TextSpan(children: [
                pw.TextSpan(
                    text: '${f.key}: ',
                    style: pw.TextStyle(font: bold, fontSize: 13)),
                pw.TextSpan(text: f.value, style: const pw.TextStyle(fontSize: 13)),
              ]),
            ),
          ),
        if (e.description.trim().isNotEmpty) ...[
          pw.SizedBox(height: 12),
          pw.Text(e.description.trim(),
              style: const pw.TextStyle(fontSize: 13, lineSpacing: 3)),
        ],
        if (images.isNotEmpty) pw.SizedBox(height: 18),
        // Фото идут «строками» по два: слева и справа. Ширина страницы A4 минус поля
        // = 523 pt, поэтому ячейка (523 − 12) / 2 = 255 pt.
        if (images.isNotEmpty)
          pw.Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final img in images)
                pw.SizedBox(
                  width: 255,
                  height: 255,
                  child: pw.ClipRRect(
                    horizontalRadius: 10,
                    verticalRadius: 10,
                    child: pw.Image(img, fit: pw.BoxFit.cover),
                  ),
                ),
            ],
          ),
      ],
    ));
    return doc.save();
  }
}
