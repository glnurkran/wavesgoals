import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../l10n/app_language.dart';
import '../utils/format.dart';
import 'certificate_pdf.dart';

/// Türkçe ve İngilizce metin çifti.
typedef Bilingual = (String, String);

String trPair(Bilingual text) => tr(text.$1, text.$2);

/// Güvenlik öz değerlendirmesinin sorulduğu başlıklar ve maddeler.
const Map<Bilingual, List<Bilingual>> riskChecklist = {
  ('Personel Eğitimi', 'Crew Training'): [
    (
      'Mürettebat, kullanılan yakıtın yangın ve sağlık riskleri için eğitildi',
      'Crew trained on the fire and health risks of the fuel in use',
    ),
    (
      'Kişisel koruyucu donanım kullanımı uygulamalı gösterildi',
      'Use of personal protective equipment demonstrated in practice',
    ),
    ('Eğitim kayıtları güncel', 'Training records are up to date'),
  ],
  ('Sızıntı Önleme Altyapısı', 'Leak Prevention Systems'): [
    (
      'Yakıt hatları ve bağlantıları sızıntıya karşı kontrol edildi',
      'Fuel lines and connections checked for leaks',
    ),
    (
      'Gaz ve sızıntı dedektörleri test edildi',
      'Gas and leak detectors tested',
    ),
    (
      'Havalandırma ve acil yakıt kesme sistemi test edildi',
      'Ventilation and emergency fuel shut-off tested',
    ),
  ],
  ('Acil Müdahale Protokolü', 'Emergency Response Protocol'): [
    (
      'Yazılı acil durum planı gemide mevcut',
      'Written emergency plan on board',
    ),
    (
      'Son üç ayda yangın veya sızıntı tatbikatı yapıldı',
      'Fire or leak drill held in the last three months',
    ),
    (
      'Yakıta uygun söndürme ekipmanı hazır',
      'Firefighting equipment suited to the fuel is ready',
    ),
  ],
};

/// İşaretlenen maddelerin tüm maddelere oranı (0–100).
int riskScore(Set<Bilingual> checked) {
  final items = riskChecklist.values.expand((items) => items);
  return (items.where(checked.contains).length * 100 / items.length).round();
}

Future<Uint8List> buildRiskReportPdf({
  required String shipName,
  required String imoNumber,
  required Set<Bilingual> checked,
  required DateTime date,
}) async {
  final pdf = pw.Document(theme: await loadPdfTheme());
  String two(int number) => number.toString().padLeft(2, '0');

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (context) => [
        pw.Text(
          tr(
            'Yakıt Güvenliği Öz Değerlendirmesi',
            'Fuel Safety Self-Assessment',
          ),
          style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Text(tr('Gemi: $shipName', 'Ship: $shipName')),
        pw.Text(tr('IMO No: $imoNumber', 'IMO No: $imoNumber')),
        pw.Text(
          tr(
            'Tarih: ${two(date.day)}.${two(date.month)}.${date.year}',
            'Date: ${date.year}-${two(date.month)}-${two(date.day)}',
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          tr(
            'Tamamlanan maddeler: ${formatPercent(riskScore(checked).toDouble())}',
            'Completed items: ${formatPercent(riskScore(checked).toDouble())}',
          ),
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        for (final MapEntry(key: title, value: items)
            in riskChecklist.entries) ...[
          pw.SizedBox(height: 18),
          pw.Text(
            trPair(title),
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.Divider(color: PdfColors.grey400),
          for (final item in items)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 4),
              child: pw.Row(
                children: [
                  pw.Expanded(child: pw.Text(trPair(item))),
                  pw.SizedBox(width: 20),
                  pw.Text(
                    checked.contains(item)
                        ? tr('Evet', 'Yes')
                        : tr('Hayır', 'No'),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ),
        ],
        pw.SizedBox(height: 30),
        pw.Text(
          tr(
            'Yanıtlar kullanıcının kendi beyanıdır; bağımsız olarak '
                'doğrulanmamıştır. Bu belge resmi bir denetim veya sigorta '
                'değerlendirmesi değildir.',
            'Answers are self-declared by the user and have not been independently verified. This document is not an official inspection or insurance assessment.',
          ),
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
        ),
      ],
    ),
  );
  return pdf.save();
}
