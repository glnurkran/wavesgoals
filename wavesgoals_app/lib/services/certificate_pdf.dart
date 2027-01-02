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
/// uygulamayla birlikte gelir.
Future<pw.ThemeData> loadPdfTheme() async => pw.ThemeData.withFont(
  base: pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Regular.ttf')),
  bold: pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf')),
);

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
            pw.Text(
              tr('WAVESGOALS SKOR BELGESİ', 'WAVESGOALS SCORE CERTIFICATE'),
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 24),
            pw.Text(
              '${cii.score} / 100',
              style: pw.TextStyle(
                fontSize: 52,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue900,
              ),
            ),
            pw.Text(
              tr(
                'Sınıf ${cii.grade.label} - ${cii.grade.description}',
                'Class ${cii.grade.label} - ${cii.grade.description}',
              ),
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 20),
            pw.Divider(color: PdfColors.grey400),
            for (final (label, value) in rows) _infoRow(label, value),
            pw.SizedBox(height: 24),
            pw.Text(
              tr(
                "CII değerleri g CO2 / (kapasite x deniz mili) birimindedir ve IMO formülüyle "
                    "hesaplanmıştır. Belge, kullanıcının girdiği bir günlük veriye dayanır; "
                    "bağımsız olarak doğrulanmamıştır ve resmi bir uyum belgesi değildir. "
                    "Resmi sınıf bir yılın toplam verisiyle verilir.",
                'CII values are in g CO2 / (capacity x nautical mile), calculated with the IMO formula. This document is based on one day of data entered by the user; it has not been independently verified and is not an official compliance document. The official rating uses a full year of data.',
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

pw.Widget _infoRow(String label, String value) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 6),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 13),
        ),
        pw.SizedBox(width: 20),
        pw.Expanded(
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}
