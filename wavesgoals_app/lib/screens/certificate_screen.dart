import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/daily_record.dart';
import '../models/user_session.dart';
import '../services/certificate_pdf.dart';
import '../services/emissions.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/content_width.dart';
import '../widgets/pdf_button.dart';

/// Bir yılın kayıtlarından hesaplanan skoru belgeler. Yeterli günü olan ve
/// gereken CII'yi karşılayan (C ve üzeri) gemiler PDF alabilir.
class CertificateScreen extends StatefulWidget {
  const CertificateScreen({super.key});

  @override
  State<CertificateScreen> createState() => _CertificateScreenState();
}

class _CertificateScreenState extends State<CertificateScreen> {
  int? _year;

  @override
  Widget build(BuildContext context) {
    final session = UserSession();
    final years = session.recordYears;
    final year = _year ?? session.mainYear;
    final summary = session.yearSummary(year);
    final days = summary.records.length;
    final cii = session.yearCii(summary);
    final eligible = canIssueCertificate(summary);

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
              if (years.length > 1)
                Row(
                  children: [
                    Text(context.tr('Yıl', 'Year')),
                    const SizedBox(width: 12),
                    DropdownButton<int>(
                      value: year,
                      items: [
                        for (final value in years)
                          DropdownMenuItem(value: value, child: Text('$value')),
                      ],
                      onChanged: (value) => setState(() => _year = value),
                    ),
                  ],
                ),
              _buildPreview(context, summary, cii, eligible),
              const SizedBox(height: 25),
              if (!eligible) ...[
                Text(
                  days < minCertificateDays
                      ? context.tr(
                          '$days / $minCertificateDays gün tamamlandı',
                          '$days / $minCertificateDays days completed',
                        )
                      : cii == null
                      ? missingClassReason(summary)
                      : context.tr(
                          'Yıllık sınıf C veya üzeri olmalıdır.',
                          'The annual class must be C or above.',
                        ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: mutedText),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                context.tr(
                  'Resmi uyum belgesi değildir.',
                  'Not an official compliance document.',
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
                        rows: certificateRows(summary, cii, DateTime.now()),
                        cii: cii!,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreview(
    BuildContext context,
    YearSummary summary,
    CiiResult? cii,
    bool eligible,
  ) {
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
          for (final (label, value) in certificateRows(
            summary,
            cii,
            DateTime.now(),
          ))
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
List<(String, String)> certificateRows(
  YearSummary summary,
  CiiResult? cii,
  DateTime issued,
) {
  final session = UserSession();
  final type = session.shipType;
  final capacity = session.capacity;
  final records = summary.records;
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
    if (records.isNotEmpty) ...[
      (
        tr('Dönem', 'Period'),
        '${formatDate(records.first.date)} – ${formatDate(records.last.date)}',
      ),
      (
        tr('Kayıtlı gün', 'Days recorded'),
        tr(
          '${records.length} (${summary.portDays} limanda)',
          '${records.length} (${summary.portDays} in port)',
        ),
      ),
      (
        tr('Yakıt', 'Fuel'),
        '${formatNumber(summary.fuelTons, decimals: 1)} $ton '
            '(${{for (final record in records) record.fuel.name}.join(', ')})',
      ),
      (
        tr('Mesafe', 'Distance'),
        '${formatNumber(summary.distanceNm)} ${tr('deniz mili', 'nm')}',
      ),
      (
        tr('CO₂ emisyonu', 'CO₂ emissions'),
        '${formatNumber(summary.co2, decimals: 1)} $ton',
      ),
    ],
    if (cii != null) ...[
      (
        tr('Geminin CII değeri', 'Attained CII'),
        formatNumber(cii.attained, decimals: 2),
      ),
      (
        tr('Gereken CII (${summary.year})', 'Required CII (${summary.year})'),
        formatNumber(cii.required, decimals: 2),
      ),
    ],
    (tr('Düzenleme tarihi', 'Issued on'), formatDate(issued)),
  ];
}
