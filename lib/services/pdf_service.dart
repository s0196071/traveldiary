import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models.dart';
import '../theme.dart';

/// Выгрузка записи в PDF (с фотографиями). Шрифт встроен в приложение,
/// поэтому русский текст работает без интернета.
class PdfService {
  static Future<void> export(Entry e) async {
    final bytes = await build(e);
    final name = e.title.replaceAll(RegExp(r'[^\wа-яА-ЯёЁ ]'), '').trim();
    await Printing.sharePdf(
        bytes: bytes, filename: '${name.isEmpty ? 'zapis' : name}.pdf');
  }

  static Future<Uint8List> build(Entry e) async {
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'));
    final green = PdfColor.fromInt(AppColors.green.toARGB32());
    final paper = PdfColor.fromInt(AppColors.bg.toARGB32());
    final gray = PdfColor.fromInt(0xFF777777);

    final facts = <MapEntry<String, String>>[
      MapEntry('Место', e.place?.label ?? 'не выбрано'),
      if (e.dateLabel != null) MapEntry('Даты', e.dateLabel!),
      if (e.budget != null) MapEntry('Бюджет', fmtMoney(e.budget!)),
      if (e.people != null) MapEntry('Количество человек', fmtPeople(e.people!)),
      if (e.type != null) MapEntry('Тип', e.type!),
      if (e.lodging != null) MapEntry('Жильё', e.lodging!),
      if (e.transport != null) MapEntry('Транспорт', e.transport!),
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
        pw.Text(e.kind == EntryKind.plan ? 'План поездки' : 'Поездка',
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
        for (final img in images)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 12),
            child: pw.Center(
              child: pw.ClipRRect(
                horizontalRadius: 10,
                verticalRadius: 10,
                child: pw.Image(img, height: 300, fit: pw.BoxFit.contain),
              ),
            ),
          ),
      ],
    ));
    return doc.save();
  }
}
