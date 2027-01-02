import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../l10n/app_language.dart';
import 'emissions.dart';

const _badgeSvg =
    '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">'
    '<circle cx="12" cy="12" r="11" fill="#4CAF50"/>'
    '<path d="M6.5 12.5 L10.5 16.5 L17.5 8.5" fill="none" stroke="#FFFFFF" stroke-width="2.4"/>'
    '</svg>';

/// PDF'in yerleşik yazı tipleri Türkçe karakterleri içermediği için Roboto
/// uygulamayla birlikte gelir. Metin yazmadan önce çağrılmalıdır.
Future<pw.ThemeData> loadPdfTheme() async {
  final regular = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
  final bold = await rootBundle.load('assets/fonts/Roboto-Bold.ttf');
  _printable ??= _printableCharacters(regular);
  return pw.ThemeData.withFont(
    base: pw.Font.ttf(regular),
    bold: pw.Font.ttf(bold),
  );
}

/// Yazı tipindeki her karakterin PDF'e yazılacak karşılığı.
Map<int, int>? _printable;

/// Kütüphane, aynı şekli paylaşan iki karakterden (ör. iki farklı Ω) ikincisini
/// yanlış yazar; hepsi şeklin ilk karakterine indirgenir.
Map<int, int> _printableCharacters(ByteData font) {
  final glyphs = TtfParser(font).charToGlyphIndexMap;
  final first = <int, int>{};
  for (final character in glyphs.keys.toList()..sort()) {
    first.putIfAbsent(glyphs[character]!, () => character);
  }
  return {
    for (final MapEntry(key: character, value: glyph) in glyphs.entries)
      if (glyph != 0) character: first[glyph]!,
  };
}

/// Metni PDF'e yazılabilir hale getirir. Yazı tipinde ₂ yoktur; ≤ ve ≥ pdf
/// paketinin 3.11.3 sürümünü çökertir. Kalan bilinmeyenler (ör. emoji) ? olur.
String pdfText(String text) => String.fromCharCodes([
  for (final character
      in text
          .replaceAll('₂', '2')
          .replaceAll('≤', '<=')
          .replaceAll('≥', '>=')
          .runes)
    character == 10 ? 10 : _printable?[character] ?? 0x3F,
]);

/// PDF'e metin yazmanın tek yolu; doğrudan pw.Text kullanılmamalı.
pw.Text pdfLabel(String text, {pw.TextStyle? style, pw.TextAlign? textAlign}) =>
    pw.Text(pdfText(text), style: style, textAlign: textAlign);

/// Skor belgesini tek sayfalık PDF olarak üretir.
Future<Uint8List> buildCertificatePdf({
  required List<(String, String)> rows,
  required CiiResult cii,
}) async {
  final pdf = pw.Document(theme: await loadPdfTheme());

  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (context) => pw.Container(
        width: double.infinity,
        height: double.infinity,
        padding: const pw.EdgeInsets.all(30),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.green, width: 4),
          borderRadius: pw.BorderRadius.circular(20),
        ),
        child: pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            pw.SvgImage(svg: _badgeSvg, width: 64, height: 64),
            pw.SizedBox(height: 16),
            pdfLabel(
              tr('WAVESGOALS SKOR BELGESİ', 'WAVESGOALS SCORE CERTIFICATE'),
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 24),
            pdfLabel(
              '${cii.score} / 100',
              style: pw.TextStyle(
                fontSize: 52,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue900,
              ),
            ),
            pdfLabel(
              tr(
                'Sınıf ${cii.grade.label} - ${cii.grade.description}',
                'Class ${cii.grade.label} - ${cii.grade.description}',
              ),
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 20),
            pw.Divider(color: PdfColors.grey400),
            for (final (label, value) in rows) pdfInfoRow(label, value),
            pw.SizedBox(height: 24),
            pdfLabel(
              tr(
                'CII değerleri g CO2 / (kapasite x deniz mili) birimindedir ve IMO formülüyle '
                    'hesaplanmıştır. Belge, kullanıcının girdiği günlük kayıtlara dayanır; '
                    'bağımsız olarak doğrulanmamıştır ve resmi bir uyum belgesi değildir. '
                    'Resmi sınıf, geminin yıl boyunca yaktığı bütün yakıtla verilir.',
                'CII values are in g CO2 / (capacity x nautical mile), calculated with the IMO formula. This document is based on daily records entered by the user; it has not been independently verified and is not an official compliance document. The official rating uses all fuel burned during the year.',
              ),
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ],
        ),
      ),
    ),
  );

  return pdf.save();
}

pw.Widget pdfInfoRow(String label, String value) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 6),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pdfLabel(
          label,
          style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 13),
        ),
        pw.SizedBox(width: 20),
        pw.Expanded(
          child: pdfLabel(
            value,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}
