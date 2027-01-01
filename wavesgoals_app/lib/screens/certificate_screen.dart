import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../l10n/app_language.dart';
import '../services/certificate_pdf.dart';
import '../services/emissions.dart';
import '../widgets/content_width.dart';

class CertificateScreen extends StatelessWidget {
  // Ana ekrandan gelen veriler
  final int? guncelSkor; // Skor hesaplanamadıysa null
  final String gemiAdi;
  final String imoNumber;
  final String yakitTipi;

  const CertificateScreen({
    super.key,
    required this.guncelSkor,
    required this.gemiAdi,
    required this.imoNumber,
    required this.yakitTipi,
  });

  /// Belge almak için gereken en düşük skor (C sınıfı ve üzeri):
  /// gemi, gereken CII değerini karşılıyor demektir.
  static final int minScore = CiiGrade.c.minScore;

  bool get _eligible => (guncelSkor ?? 0) >= minScore;

  Future<void> _generateAndDownloadPdf(BuildContext context) async {
    final bytes = await buildCertificatePdf(
      shipName: gemiAdi,
      imoNumber: imoNumber,
      fuelType: yakitTipi,
      score: guncelSkor!,
    );

    // PDF'i indir/paylaş
    await Printing.sharePdf(
      bytes: bytes,
      filename: tr('wavesgoals_skor_belgesi.pdf', 'wavesgoals_certificate.pdf'),
    );

    // Kullanıcıya bilgi ver
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr("PDF oluşturuldu.", "The PDF has been created."),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F9),
      appBar: AppBar(
        title: Text(
          context.tr("Skor Belgesi", "Score Certificate"),
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0D1B2A),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: ContentWidth(
          maxWidth: 560,
          child: Column(
            children: [
              // --- SERTİFİKA GÖRSEL ALANI ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 30),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _eligible
                        ? Colors.green.shade400
                        : Colors.orange.shade300,
                    width: 2,
                  ),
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
                    Icon(
                      _eligible ? Icons.verified : Icons.info_outline,
                      color: _eligible ? Colors.green : Colors.orange,
                      size: 80,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _eligible
                          ? context.tr(
                              "WAVESGOALS SKOR BELGESİ",
                              "WAVESGOALS SCORE CERTIFICATE",
                            )
                          : context.tr(
                              "BELGE KOŞULU SAĞLANMADI",
                              "REQUIREMENT NOT MET",
                            ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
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
                    _buildInfoRow(
                      context.tr("Gemi Adı:", "Ship Name:"),
                      gemiAdi,
                    ),
                    _buildInfoRow("IMO No:", imoNumber),
                    _buildInfoRow(
                      context.tr("Yakıt Türü:", "Fuel Type:"),
                      yakitTipi,
                    ),
                    const SizedBox(height: 50),
                    Text(
                      context.tr("GÜNCEL SKOR", "CURRENT SCORE"),
                      style: TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 14,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      guncelSkor == null ? "-" : "$guncelSkor / 100",
                      style: const TextStyle(
                        fontSize: 54,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B263B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              if (!_eligible) ...[
                Text(
                  guncelSkor == null
                      ? context.tr(
                          "Skor henüz hesaplanmadı. Ana ekranda gemi bilgilerini, yakıtı ve mesafeyi girin.",
                          "No score yet. Enter the ship details, fuel and distance on the home screen.",
                        )
                      : context.tr(
                          "Belge için en az $minScore puan (C sınıfı) gerekir.",
                          "The certificate requires at least $minScore points (class C).",
                        ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.blueGrey),
                ),
                const SizedBox(height: 12),
              ],

              Text(
                context.tr(
                  "WavesGoals prototipinin skor belgesidir, resmi bir uyum belgesi değildir.",
                  "Issued by the WavesGoals prototype; not an official compliance document.",
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.blueGrey),
              ),
              const SizedBox(height: 12),

              // --- PDF İNDİR BUTONU ---
              Container(
                width: double.infinity,
                height: 60,
                decoration: BoxDecoration(
                  color: _eligible ? const Color(0xFF0D1B2A) : Colors.grey,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: ElevatedButton.icon(
                  onPressed: _eligible
                      ? () => _generateAndDownloadPdf(context)
                      : null,
                  icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
                  label: Text(
                    context.tr("PDF BELGESİNİ İNDİR", "DOWNLOAD PDF"),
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
      ),
    );
  }

  // Bilgi Satırı Yardımcı Widget
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
