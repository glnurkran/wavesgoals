import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'certificate_pdf.dart';

/// Güvenlik öz değerlendirmesinin sorulduğu başlıklar ve maddeler.
const riskChecklist = {
  'Personel Eğitimi': [
    'Mürettebat, kullanılan yakıtın yangın ve sağlık riskleri için eğitildi',
    'Kişisel koruyucu donanım kullanımı uygulamalı gösterildi',
    'Eğitim kayıtları güncel',
  ],
  'Sızıntı Önleme Altyapısı': [
    'Yakıt hatları ve bağlantıları sızıntıya karşı kontrol edildi',
    'Gaz ve sızıntı dedektörleri test edildi',
    'Havalandırma ve acil yakıt kesme sistemi test edildi',
  ],
  'Acil Müdahale Protokolü': [
    'Yazılı acil durum planı gemide mevcut',
    'Son üç ayda yangın veya sızıntı tatbikatı yapıldı',
    'Yakıta uygun söndürme ekipmanı hazır',
  ],
};

/// İşaretlenen maddelerin tüm maddelere oranı (0–100).
int riskScore(Set<String> checked) {
  final items = riskChecklist.values.expand((items) => items);
  return (items.where(checked.contains).length * 100 / items.length).round();
}

Future<Uint8List> buildRiskReportPdf({
  required String shipName,
  required String imoNumber,
  required Set<String> checked,
  required DateTime date,
}) async {
  final pdf = pw.Document(theme: await loadPdfTheme());
  String two(int number) => number.toString().padLeft(2, '0');

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (context) => [
        pw.Text(
          'Yakıt Güvenliği Öz Değerlendirmesi',
          style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Text('Gemi: $shipName'),
        pw.Text('IMO No: $imoNumber'),
        pw.Text('Tarih: ${two(date.day)}.${two(date.month)}.${date.year}'),
        pw.SizedBox(height: 12),
        pw.Text(
          'Tamamlanan maddeler: %${riskScore(checked)}',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        for (final MapEntry(key: title, value: items)
            in riskChecklist.entries) ...[
          pw.SizedBox(height: 18),
          pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.Divider(color: PdfColors.grey400),
          for (final item in items)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 4),
              child: pw.Row(
                children: [
                  pw.Expanded(child: pw.Text(item)),
                  pw.SizedBox(width: 20),
                  pw.Text(
                    checked.contains(item) ? 'Evet' : 'Hayır',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ),
        ],
        pw.SizedBox(height: 30),
        pw.Text(
          'Yanıtlar kullanıcının kendi beyanıdır; bağımsız olarak '
          'doğrulanmamıştır. Bu belge resmi bir denetim veya sigorta '
          'değerlendirmesi değildir.',
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
        ),
      ],
    ),
  );
  return pdf.save();
}
