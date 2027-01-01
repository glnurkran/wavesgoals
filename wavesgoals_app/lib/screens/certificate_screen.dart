import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/certificate_pdf.dart';
import '../services/emissions.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/content_width.dart';
import '../widgets/pdf_button.dart';

/// Ana ekrana girilen günlük verinin skorunu belgeler. C sınıfı ve üzeri,
/// yani gereken CII değerini karşılayan gemiler PDF alabilir.
class CertificateScreen extends StatelessWidget {
  const CertificateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cii = UserSession().dailyCii(DateTime.now().year);
    final eligible = cii != null && cii.grade.compliant;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F9),
      appBar: AppBar(
        title: Text(context.tr("Skor Belgesi", "Score Certificate")),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ContentWidth(
          maxWidth: 560,
          child: Column(
            children: [
              _buildPreview(context, cii, eligible),
              const SizedBox(height: 25),
              if (!eligible) ...[
                Text(
                  cii == null
                      ? context.tr(
                          "Skor henüz hesaplanmadı. Ana ekranda gemi bilgilerini, yakıtı ve mesafeyi girin.",
                          "No score yet. Enter the ship details, fuel and distance on the home screen.",
                        )
                      : context.tr(
                          "Belge için en az ${CiiGrade.c.minScore} puan (C sınıfı) gerekir.",
                          "The certificate requires at least ${CiiGrade.c.minScore} points (class C).",
                        ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: mutedText),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                context.tr(
                  "Sizin girdiğiniz bir günlük veriye dayanır; resmi bir uyum belgesi değildir.",
                  "Based on one day of data you entered; not an official compliance document.",
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: mutedText),
              ),
              const SizedBox(height: 12),
              PdfButton(
                label: context.tr("PDF BELGESİNİ İNDİR", "DOWNLOAD PDF"),
                filename: context.tr(
                  'wavesgoals_skor_belgesi.pdf',
                  'wavesgoals_certificate.pdf',
                ),
                buildPdf: eligible
                    ? () => buildCertificatePdf(
                        rows: certificateRows(cii, DateTime.now()),
                        cii: cii,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreview(BuildContext context, CiiResult? cii, bool eligible) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: eligible ? Colors.green.shade400 : Colors.orange.shade300,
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
        children: [
          Icon(
            eligible ? Icons.verified : Icons.info_outline,
            color: eligible ? Colors.green : Colors.orange,
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            eligible
                ? context.tr(
                    "WAVESGOALS SKOR BELGESİ",
                    "WAVESGOALS SCORE CERTIFICATE",
                  )
                : context.tr("BELGE KOŞULU SAĞLANMADI", "REQUIREMENT NOT MET"),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            cii == null ? "-" : "${cii.score} / 100",
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1B263B),
            ),
          ),
          if (cii != null)
            Text(
              context.tr(
                "Sınıf ${cii.grade.label} · ${cii.grade.description}",
                "Class ${cii.grade.label} · ${cii.grade.description}",
              ),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Divider(height: 1),
          ),
          for (final (label, value) in certificateRows(cii, DateTime.now()))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(color: mutedText),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Belgede ekranda ve PDF'te aynı sırayla yazan bilgiler.
List<(String, String)> certificateRows(CiiResult? cii, DateTime date) {
  final session = UserSession();
  final type = session.shipType;
  final fuel = session.fuelType;
  final capacity = session.capacity;
  final fuelTons = session.dailyFuelTons;
  final distance = session.dailyDistanceNm;
  final none = tr('Belirtilmedi', 'Not specified');
  final ton = tr('ton', 't');

  return [
    (tr('Gemi adı', 'Ship name'), session.shipName ?? none),
    (tr('IMO numarası', 'IMO number'), session.imoNumber ?? none),
    (tr('Gemi türü', 'Ship type'), type?.label ?? none),
    if (capacity != null)
      (
        tr('Kapasite', 'Capacity'),
        '${formatNumber(capacity)} ${type?.capacityUnit ?? ''}'.trim(),
      ),
    if (fuel != null && fuelTons != null)
      (
        tr('Günlük yakıt', 'Daily fuel'),
        '${formatNumber(fuelTons, decimals: 1)} $ton ${fuel.name}',
      ),
    if (distance != null)
      (
        tr('Günlük mesafe', 'Daily distance'),
        '${formatNumber(distance)} ${tr('deniz mili', 'nm')}',
      ),
    if (cii != null) ...[
      (
        tr('Geminin CII değeri', 'Attained CII'),
        formatNumber(cii.attained, decimals: 2),
      ),
      (
        tr('Gereken CII (${date.year})', 'Required CII (${date.year})'),
        formatNumber(cii.required, decimals: 2),
      ),
    ],
    (tr('Düzenleme tarihi', 'Issued on'), formatDate(date)),
  ];
}
