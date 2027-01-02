import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../l10n/app_language.dart';
import '../models/daily_record.dart';
import '../models/user_session.dart';
import '../utils/format.dart';
import 'calculation_steps.dart';
import 'certificate_pdf.dart';
import 'emissions.dart';

const _blue = PdfColor.fromInt(0xFF023E8A);

/// Bir günün verisi, sonucu ve hesap adımları.
Future<Uint8List> buildDailyReportPdf(DailyRecord record) async {
  final session = UserSession();
  final cii = session.recordCii(record);
  final ton = tr('ton', 't');
  return _build(
    title: tr('Günlük Emisyon Raporu', 'Daily Emission Report'),
    period: formatDate(record.date),
    children: [
      _heading(tr('Sonuçlar', 'Results')),
      _row(
        tr('Yakıt', 'Fuel'),
        '${formatNumber(record.fuelTons, decimals: 1)} $ton ${record.fuel.name}',
      ),
      _row(
        tr('Mesafe', 'Distance'),
        record.inPort
            ? tr('Limanda', 'In port')
            : '${formatNumber(record.distanceNm)} ${tr('deniz mili', 'nm')}',
      ),
      _row(
        tr('CO₂ emisyonu', 'CO₂ emissions'),
        '${formatNumber(record.co2, decimals: 1)} $ton',
      ),
      _row(
        tr('EU ETS maliyeti', 'EU ETS cost'),
        _ets(record.ghg, record.date.year),
      ),
      _row(
        tr('Günlük sınıf', 'Daily class'),
        cii != null && cii.plausible ? _grade(cii) : '-',
      ),
      _heading(tr('Hesap adımları', 'Calculation steps')),
      for (final (title, formula) in calculationSteps(record))
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 8),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pdfLabel(
                title,
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey700,
                ),
              ),
              pdfLabel(formula, style: const pw.TextStyle(fontSize: 11)),
            ],
          ),
        ),
    ],
  );
}

/// Yılın toplamları, skorun değişimi ve aylık tablo.
Future<Uint8List> buildAnnualReportPdf(YearSummary summary) async {
  final session = UserSession();
  final cii = session.yearCii(summary);
  final ton = tr('ton', 't');
  final points = [
    for (final point in session.scorePoints)
      if (point.date.year == summary.year) point,
  ];
  final months = {for (final record in summary.records) record.date.month};

  return _build(
    title: tr('Yıllık Emisyon Raporu', 'Annual Emission Report'),
    period:
        '${formatDate(summary.records.first.date)} – ${formatDate(summary.records.last.date)}',
    children: [
      _heading(tr('${summary.year} toplamları', '${summary.year} totals')),
      _row(tr('Yıllık sınıf', 'Annual class'), cii == null ? '-' : _grade(cii)),
      if (cii != null)
        _row(
          tr('CII: gemi / gereken', 'CII: attained / required'),
          '${formatNumber(cii.attained, decimals: 2)} / ${formatNumber(cii.required, decimals: 2)}',
        ),
      _row(
        tr('Kayıtlı gün', 'Days recorded'),
        tr(
          '${summary.records.length} (${summary.portDays} limanda)',
          '${summary.records.length} (${summary.portDays} in port)',
        ),
      ),
      _row(
        tr('Yakıt', 'Fuel'),
        '${formatNumber(summary.fuelTons, decimals: 1)} $ton',
      ),
      _row(
        tr('Mesafe', 'Distance'),
        '${formatNumber(summary.distanceNm)} ${tr('deniz mili', 'nm')}',
      ),
      _row(
        tr('CO₂ emisyonu', 'CO₂ emissions'),
        '${formatNumber(summary.co2, decimals: 1)} $ton',
      ),
      _row(
        tr('EU ETS maliyeti', 'EU ETS cost'),
        _ets(summary.ghg, summary.year),
      ),
      if (points.length > 1) ...[
        _heading(tr('Günlük skor (0–100)', 'Daily score (0–100)')),
        _chart(points),
      ],
      _heading(tr('Aylık tablo', 'Monthly table')),
      pw.TableHelper.fromTextArray(
        headerStyle: pw.TextStyle(
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
        headerDecoration: const pw.BoxDecoration(color: _blue),
        cellStyle: const pw.TextStyle(fontSize: 10),
        border: pw.TableBorder.all(color: PdfColors.grey400, width: .5),
        cellAlignments: {
          for (var column = 1; column < 6; column++)
            column: pw.Alignment.centerRight,
        },
        headers: [
          tr('Ay', 'Month'),
          tr('Gün', 'Days'),
          tr('Yakıt ($ton)', 'Fuel ($ton)'),
          tr('Deniz mili', 'Distance (nm)'),
          'CO2 ($ton)',
          tr('Sınıf', 'Class'),
        ],
        data: [
          for (final month in months)
            _monthRow(
              month,
              YearSummary(summary.year, [
                for (final record in summary.records)
                  if (record.date.month == month) record,
              ]),
            ),
        ],
      ),
    ],
  );
}

List<String> _monthRow(int month, YearSummary summary) => [
  '${month.toString().padLeft(2, '0')}.${summary.year}',
  '${summary.records.length}',
  formatNumber(summary.fuelTons, decimals: 1),
  formatNumber(summary.distanceNm),
  formatNumber(summary.co2, decimals: 1),
  UserSession().yearCii(summary)?.grade.label ?? '-',
];

pw.Widget _chart(List<ScorePoint> points) {
  final first = points.first.date;
  final days = points.last.date.difference(first).inDays;
  const style = pw.TextStyle(fontSize: 9, color: PdfColors.grey700);
  return pw.Column(
    children: [
      pw.SizedBox(
        height: 150,
        child: pw.Chart(
          grid: pw.CartesianGrid(
            xAxis: pw.FixedAxis([0, days], format: (_) => ''),
            yAxis: pw.FixedAxis(
              [0, 30, 50, 70, 85, 100],
              divisions: true,
              divisionsColor: PdfColors.grey300,
              textStyle: style,
            ),
          ),
          datasets: [
            pw.LineDataSet(
              data: [
                for (final point in points)
                  pw.PointChartValue(
                    point.date.difference(first).inHours / 24,
                    point.score.toDouble(),
                  ),
              ],
              drawPoints: false,
              color: _blue,
              lineWidth: 1.5,
            ),
          ],
        ),
      ),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pdfLabel(formatDate(first), style: style),
          pdfLabel(formatDate(points.last.date), style: style),
        ],
      ),
    ],
  );
}

String _grade(CiiResult cii) => tr(
  '${cii.grade.label} - ${cii.grade.description} (${cii.score} puan)',
  '${cii.grade.label} - ${cii.grade.description} (${cii.score} points)',
);

String _ets(double ghg, int year) {
  final session = UserSession();
  return session.shipType?.etsApplies(session.capacity) ?? true
      ? '${formatNumber(etsCost(ghg, VoyageScope.insideEu, year, session.carbonPrice))} €'
      : tr('Kapsam dışı', 'Out of scope');
}

pw.Widget _row(String label, String value) => pw.Padding(
  padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
  child: pw.Row(
    children: [
      pdfLabel(
        label,
        style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
      ),
      pw.SizedBox(width: 20),
      pw.Expanded(
        child: pdfLabel(
          value,
          textAlign: pw.TextAlign.right,
          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
        ),
      ),
    ],
  ),
);

pw.Widget _heading(String text) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 14, bottom: 5),
  child: pdfLabel(
    text,
    style: pw.TextStyle(
      fontSize: 14,
      fontWeight: pw.FontWeight.bold,
      color: _blue,
    ),
  ),
);

Future<Uint8List> _build({
  required String title,
  required String period,
  required List<pw.Widget> children,
}) async {
  final session = UserSession();
  final type = session.shipType;
  final none = tr('Belirtilmedi', 'Not specified');
  final pdf = pw.Document(theme: await loadPdfTheme());
  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (context) => [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pdfLabel(
              title,
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
            ),
            pdfLabel(
              'WavesGoals',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: _blue),
            ),
          ],
        ),
        pdfLabel(period, style: const pw.TextStyle(color: PdfColors.grey700)),
        _heading(tr('Gemi', 'Ship')),
        _row(tr('Gemi adı', 'Ship name'), session.shipName ?? none),
        _row(tr('IMO numarası', 'IMO number'), session.imoNumber ?? none),
        _row(tr('Gemi türü', 'Ship type'), type?.label ?? none),
        if (session.capacity != null)
          _row(
            tr('Kapasite', 'Capacity'),
            '${formatNumber(session.capacity!)} ${type?.capacityUnit ?? ''}',
          ),
        ...children,
        pw.SizedBox(height: 20),
        pdfLabel(
          '${etsAssumption()} '
          '${tr('Rapor, kullanıcının girdiği verilere dayanır ve bağımsız olarak doğrulanmamıştır; resmi bir uyum belgesi değildir.', 'This report is based on data entered by the user and has not been independently verified; it is not an official compliance document.')}',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
      ],
    ),
  );
  return pdf.save();
}
