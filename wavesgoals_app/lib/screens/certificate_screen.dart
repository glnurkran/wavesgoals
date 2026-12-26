import 'package:flutter/material.dart';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class CertificateScreen extends StatelessWidget {
  // Dashboard'dan gelen veriler
  final int guncelSkor;
  final String gemiAdi;
  final String yakitTipi;

  const CertificateScreen({
    super.key,
    required this.guncelSkor,
    required this.gemiAdi,
    required this.yakitTipi,
  });

  Future<void> _generateAndDownloadPdf(BuildContext context) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(30),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.green, width: 4),
                borderRadius: pw.BorderRadius.circular(20),
              ),
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  // Pdf logosu yerine metin/ikon çizimi
                  pw.Icon(
                    pw.IconData(0xe8e8),
                    color: PdfColors.green,
                    size: 80,
                  ), // Verified icon similar code
                  pw.SizedBox(height: 20),
                  pw.Text(
                    "GREEN MARITIME COMPLIANCE",
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.black,
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 20,
                    ),
                    child: pw.Divider(thickness: 1),
                  ),
                  _buildPdfInfoRow("Gemi Adi:", gemiAdi),
                  _buildPdfInfoRow("IMO No:", "9245678"),
                  _buildPdfInfoRow("Yakit Tipi:", yakitTipi),
                  pw.SizedBox(height: 50),
                  pw.Text(
                    "GUNCEL SKOR",
                    style: const pw.TextStyle(
                      color: PdfColors.grey,
                      fontSize: 16,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    "$guncelSkor / 100",
                    style: pw.TextStyle(
                      fontSize: 60,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                  pw.SizedBox(height: 30),
                  pw.Text(
                    "Bu sertifika WavesGoals projesi kapsaminda dijital olarak olusturulmustur.",
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    // PDF'i indir/paylaş
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'waves_goals_certificate.pdf',
    );

    // Kullanıcıya bilgi ver
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("PDF başarıyla oluşturuldu ve indirilmeye hazır."),
        ),
      );
    }
  }

  pw.Widget _buildPdfInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 50, vertical: 10),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(color: PdfColors.grey, fontSize: 16),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F9),
      appBar: AppBar(
        title: const Text(
          "MIS Sertifikası",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0D1B2A),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // --- SERTİFİKA GÖRSEL ALANI ---
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.green.shade400, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.verified, color: Colors.green, size: 80),
                    const SizedBox(height: 20),
                    const Text(
                      "GREEN MARITIME COMPLIANCE",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 20,
                      ),
                      child: Divider(height: 1),
                    ),
                    _buildInfoRow("Gemi Adı:", gemiAdi),
                    _buildInfoRow("IMO No:", "9245678"),
                    _buildInfoRow("Yakıt Tipi:", yakitTipi),
                    const SizedBox(height: 50),
                    const Text(
                      "GÜNCEL SKOR",
                      style: TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 14,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "$guncelSkor / 100",
                      style: const TextStyle(
                        fontSize: 54,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B263B),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 25),

            // --- PDF İNDİR BUTONU ---
            Container(
              width: double.infinity,
              height: 60,
              decoration: BoxDecoration(
                color: const Color(0xFF0D1B2A),
                borderRadius: BorderRadius.circular(15),
              ),
              child: ElevatedButton.icon(
                onPressed: () => _generateAndDownloadPdf(context),
                icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
                label: const Text(
                  "RESMİ RAPORU (PDF) İNDİR",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Bilgi Satırı Yardımcı Widget
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
