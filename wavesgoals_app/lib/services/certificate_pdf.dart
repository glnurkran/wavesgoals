import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../l10n/app_language.dart';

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

/// MIS sertifikasını PDF olarak üretir.
Future<Uint8List> buildCertificatePdf({
  required String shipName,
  required String imoNumber,
  required String fuelType,
  required int score,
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
            pw.SvgImage(svg: _badgeSvg, width: 80, height: 80),
            pw.SizedBox(height: 20),
            pw.Text(
              tr('WAVESGOALS SKOR BELGESİ', 'WAVESGOALS SCORE CERTIFICATE'),
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 40,
                vertical: 20,
              ),
              child: pw.Divider(thickness: 1),
            ),
            _infoRow(tr('Gemi Adı:', 'Ship Name:'), shipName),
            _infoRow('IMO No:', imoNumber),
            _infoRow(tr('Yakıt Tipi:', 'Fuel Type:'), fuelType),
            pw.SizedBox(height: 50),
            pw.Text(
              tr('GÜNCEL SKOR', 'CURRENT SCORE'),
              style: const pw.TextStyle(color: PdfColors.grey, fontSize: 16),
            ),
            pw.SizedBox(height: 10),
            pw.Text(
              '$score / 100',
              style: pw.TextStyle(
                fontSize: 60,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue900,
              ),
            ),
            pw.SizedBox(height: 30),
            pw.Text(
              tr(
                'Bu belge WavesGoals prototipi tarafından üretilmiştir; resmi bir '
                    'uyum belgesi değildir.',
                'This document was produced by the WavesGoals prototype; it is not an official compliance document.',
              ),
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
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
    padding: const pw.EdgeInsets.symmetric(horizontal: 30, vertical: 10),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(color: PdfColors.grey, fontSize: 16),
        ),
        pw.SizedBox(width: 20),
        pw.Expanded(
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16),
          ),
        ),
      ],
    ),
  );
}
