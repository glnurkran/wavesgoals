import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/daily_record.dart';
import '../models/user_session.dart';
import '../services/emission_report_pdf.dart';
import '../services/risk_report_pdf.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/content_width.dart';
import '../widgets/home_app_bar.dart';
import '../widgets/pdf_button.dart';
import 'certificate_screen.dart';
import 'insurance_risk_screen.dart';

/// Bütün PDF'ler tek yerde.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime? _date;
  int? _year;

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cards = [
      _buildDaily(),
      _buildAnnual(),
      _buildCertificate(),
      _buildSafety(),
    ];
    return Scaffold(
      appBar: HomeAppBar(context.tr('Raporlar', 'Reports')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ContentWidth(
              maxWidth: wide ? 1120 : 640,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < cards.length; i += wide ? 2 : 1) ...[
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: cards[i]),
                          const SizedBox(width: 16),
                          Expanded(child: cards[i + 1]),
                        ],
                      )
                    else
                      cards[i],
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDaily() {
    final records = UserSession().records.reversed.take(31).toList();
    final record =
        records.where((record) => record.date == _date).firstOrNull ??
        records.firstOrNull;
    return _ReportCard(
      icon: Icons.today,
      title: context.tr('Günlük emisyon raporu', 'Daily emission report'),
      children: record == null
          ? [_buildNeedsRecord()]
          : [
              DropdownButton<DateTime>(
                value: record.date,
                items: [
                  for (final record in records)
                    DropdownMenuItem(
                      value: record.date,
                      child: Text(formatDate(record.date)),
                    ),
                ],
                onChanged: (date) => setState(() => _date = date),
              ),
              const SizedBox(height: 8),
              PdfButton(
                label: context.tr('Günlük Raporu İndir', 'Get Daily Report'),
                filename: context.tr(
                  'wavesgoals_gunluk_rapor.pdf',
                  'wavesgoals_daily_report.pdf',
                ),
                buildPdf: () => buildDailyReportPdf(record),
              ),
            ],
    );
  }

  Widget _buildAnnual() {
    final session = UserSession();
    final years = session.recordYears;
    final year = years.contains(_year) ? _year! : session.mainYear;
    return _ReportCard(
      icon: Icons.bar_chart,
      title: context.tr('Yıllık emisyon raporu', 'Annual emission report'),
      children: years.isEmpty
          ? [_buildNeedsRecord()]
          : [
              DropdownButton<int>(
                value: year,
                items: [
                  for (final value in years)
                    DropdownMenuItem(
                      value: value,
                      child: Text(
                        context.tr(
                          '$value · ${session.yearSummary(value).records.length} gün',
                          '$value · ${session.yearSummary(value).records.length} days',
                        ),
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _year = value),
              ),
              const SizedBox(height: 8),
              PdfButton(
                label: context.tr('Yıllık Raporu İndir', 'Get Annual Report'),
                filename: context.tr(
                  'wavesgoals_yillik_rapor_$year.pdf',
                  'wavesgoals_annual_report_$year.pdf',
                ),
                buildPdf: () => buildAnnualReportPdf(session.yearSummary(year)),
              ),
            ],
    );
  }

  Widget _buildCertificate() {
    final session = UserSession();
    final summary = session.yearSummary(session.mainYear);
    final days = summary.records.length;
    final cii = session.yearCii(summary);
    final ready = canIssueCertificate(summary);
    return _ReportCard(
      icon: Icons.verified_outlined,
      title: context.tr('Skor belgesi', 'Score certificate'),
      children: [
        Text(
          ready
              ? context.tr(
                  'Hazır: ${summary.year}, sınıf ${cii!.grade.label}',
                  'Ready: ${summary.year}, class ${cii.grade.label}',
                )
              : days < minCertificateDays
              ? context.tr(
                  '$days / $minCertificateDays gün tamamlandı',
                  '$days / $minCertificateDays days completed',
                )
              : context.tr(
                  'Yıllık sınıf C veya üzeri olmalıdır',
                  'The annual class must be C or above',
                ),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: ready ? successText : mutedText,
          ),
        ),
        const SizedBox(height: 12),
        _buildOpenButton(
          context.tr('Belgeyi Aç', 'Open Certificate'),
          const CertificateScreen(),
        ),
      ],
    );
  }

  Widget _buildSafety() {
    final items = riskChecklist.values.expand((items) => items);
    final done = items
        .where((item) => UserSession().completedChecks.contains(item.$1))
        .length;
    return _ReportCard(
      icon: Icons.health_and_safety_outlined,
      title: context.tr('Yakıt güvenliği raporu', 'Fuel safety report'),
      children: [
        Text(
          context.tr(
            '$done / ${items.length} madde işaretli',
            '$done / ${items.length} items ticked',
          ),
          style: const TextStyle(fontWeight: FontWeight.bold, color: mutedText),
        ),
        const SizedBox(height: 12),
        _buildOpenButton(
          context.tr('Listeyi Aç', 'Open Checklist'),
          const InsuranceRiskScreen(),
        ),
      ],
    );
  }

  Widget _buildNeedsRecord() => Text(
    context.tr('Kayıt bulunmuyor', 'No records'),
    style: const TextStyle(fontWeight: FontWeight.bold, color: mutedText),
  );

  Widget _buildOpenButton(String label, Widget screen) => OutlinedButton.icon(
    onPressed: () => _open(screen),
    icon: const Icon(Icons.arrow_forward),
    label: Text(label),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(double.infinity, 50),
    ),
  );
}

class _ReportCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;

  const _ReportCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: const Color(0xFF023E8A)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}
