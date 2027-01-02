import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/daily_record.dart';
import '../models/user_session.dart';
import '../services/account_store.dart';
import '../services/emissions.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/cii_card.dart';
import '../widgets/content_width.dart';
import '../widgets/language_button.dart';
import '../widgets/record_dialog.dart';
import '../widgets/score_chart.dart';

/// Günlük kayıtlar, skorun değişimi ve kayıtlardan hesaplanan yıllık CII.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int? _year;

  List<int> get _years =>
      {for (final record in UserSession().records) record.date.year}.toList()
        ..sort((a, b) => b.compareTo(a));

  Future<void> _edit([DailyRecord? record]) async {
    final saved = await showRecordDialog(context, record: record);
    if (saved == null || !mounted) return;
    setState(() {
      final session = UserSession();
      if (record != null) session.removeRecord(record.date);
      session.saveRecord(saved);
      _year = saved.date.year;
    });
    AccountStore.save();
  }

  void _delete(DailyRecord record) {
    setState(() => UserSession().removeRecord(record.date));
    AccountStore.save();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            tr(
              '${formatDate(record.date)} kaydı silindi.',
              'Record for ${formatDate(record.date)} deleted.',
            ),
          ),
          action: SnackBarAction(
            label: tr('Geri Al', 'Undo'),
            onPressed: () {
              UserSession().saveRecord(record);
              AccountStore.save();
              if (mounted) setState(() {});
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final session = UserSession();
    final years = _years;
    final year = years.contains(_year)
        ? _year!
        : years.firstOrNull ?? DateTime.now().year;
    final summary = session.yearSummary(year);
    final records = summary.records.reversed.toList();

    // Grafik yıl sınırında bölünmez; yıl başında da değişim görünür.
    final points = <ScorePoint>[
      for (final record in session.records)
        if (session.recordCii(record) case final result? when result.plausible)
          (date: record.date, score: result.score, grade: result.grade),
    ];

    final header = <Widget>[
      FilledButton.icon(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: Text(context.tr('Kayıt Ekle', 'Add Record')),
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, 50),
        ),
      ),
      const SizedBox(height: 16),
      if (records.isEmpty)
        _buildEmpty()
      else ...[
        if (points.length > 1) ...[
          ScoreChart(points: points),
          const SizedBox(height: 16),
        ],
        if (years.length > 1) _buildYearPicker(years, year),
        ..._buildSummary(summary),
        const SizedBox(height: 20),
        Text(
          context.tr('Kayıtlar', 'Records'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
      ],
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Geçmiş ve Yıllık CII', 'History & Annual CII')),
        actions: const [LanguageButton(color: Colors.white)],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: records.length + 1,
        itemBuilder: (context, index) => ContentWidth(
          child: index == 0
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: header,
                )
              : _buildRecord(records[index - 1]),
        ),
      ),
    );
  }

  Widget _buildEmpty() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Center(
      child: Column(
        children: [
          const Icon(Icons.timeline, size: 64, color: mutedText),
          const SizedBox(height: 16),
          Text(
            context.tr(
              'Henüz kayıt yok. Günlük yakıt ve mesafeyi kaydettikçe skorunuzun değişimini ve yıllık CII sınıfınızı burada görürsünüz.',
              'No records yet. As you save daily fuel and distance, you will see how your score changes and your annual CII class here.',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(color: mutedText),
          ),
        ],
      ),
    ),
  );

  Widget _buildYearPicker(List<int> years, int year) => Row(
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
  );

  List<Widget> _buildSummary(YearSummary summary) {
    final session = UserSession();
    final raw = session.yearCii(summary);
    final cii = raw != null && raw.plausible ? raw : null;
    final ton = context.tr('ton', 't');
    final ets = session.shipType?.etsApplies(session.capacity) ?? true;

    return [
      if (cii != null)
        CiiCard(
          title: context.tr(
            'Yıllık CII ${summary.year}: Sınıf ${cii.grade.label}',
            'Annual CII ${summary.year}: Class ${cii.grade.label}',
          ),
          cii: cii,
          note: context.tr(
            '${summary.records.length} günlük kayda göre. Resmi sınıf yıl boyunca yakılan bütün yakıtla verilir; limanda geçen günleri de ekleyin.',
            'Based on ${summary.records.length} days of records. The official rating uses all fuel burned during the year, so add days spent in port too.',
          ),
        )
      else
        _buildPanel([Text(_missingReason(summary, raw))]),
      const SizedBox(height: 16),
      _buildPanel([
        Text(
          context.tr('${summary.year} Toplamı', '${summary.year} Totals'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        for (final (label, value) in [
          (
            context.tr('Kayıtlı gün', 'Days recorded'),
            context.tr(
              '${summary.records.length} (${summary.portDays} limanda)',
              '${summary.records.length} (${summary.portDays} in port)',
            ),
          ),
          (
            context.tr('Yakıt', 'Fuel'),
            '${formatNumber(summary.fuelTons, decimals: 1)} $ton',
          ),
          (
            context.tr('Mesafe', 'Distance'),
            '${formatNumber(summary.distanceNm)} ${context.tr('deniz mili', 'nm')}',
          ),
          (
            context.tr('CO₂ emisyonu', 'CO₂ emissions'),
            '${formatNumber(summary.co2, decimals: 1)} $ton',
          ),
          (
            context.tr('EU ETS maliyeti', 'EU ETS cost'),
            ets
                ? '${formatNumber(etsCost(summary.ghg, VoyageScope.insideEu, summary.year, session.carbonPrice))} €'
                : context.tr('Kapsam dışı', 'Out of scope'),
          ),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(child: Text(label)),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        if (ets) ...[
          const SizedBox(height: 6),
          Text(
            context.tr(
              'Maliyet, bütün seferlerin AB limanları arasında olduğunu ve ton başına ${formatNumber(session.carbonPrice)} € karbon fiyatını varsayar.',
              'The cost assumes all voyages are between EU ports and a carbon price of €${formatNumber(session.carbonPrice)} per tonne.',
            ),
            style: const TextStyle(fontSize: 12, color: mutedText),
          ),
        ],
      ]),
    ];
  }

  String _missingReason(YearSummary summary, CiiResult? raw) {
    final type = UserSession().shipType;
    if (raw != null) {
      return context.tr(
        'Toplam yakıt ve mesafe birbiriyle uyumlu görünmüyor; yıllık sınıf hesaplanmadı. Kayıtları kontrol edin.',
        'Total fuel and distance do not seem to match, so no annual class was calculated. Check the records.',
      );
    }
    if (type == null || (type.hasCii && UserSession().capacity == null)) {
      return context.tr(
        'Yıllık sınıf için gemi bilgilerini girin.',
        'Enter the ship details to get an annual class.',
      );
    }
    if (type.hasCii && summary.distanceNm == 0) {
      return context.tr(
        'Yıllık sınıf için denizde geçen en az bir gün gerekir.',
        'An annual class needs at least one day at sea.',
      );
    }
    return context.tr(
      'CII bu gemiye uygulanmaz; yıllık sınıf hesaplanmaz.',
      'CII does not apply to this ship, so there is no annual class.',
    );
  }

  Widget _buildPanel(List<Widget> children) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _buildRecord(DailyRecord record) {
    final cii = UserSession().recordCii(record);
    final ton = context.tr('ton', 't');
    final details = [
      '${formatNumber(record.fuelTons, decimals: 1)} $ton ${record.fuel.name}',
      record.inPort
          ? context.tr('limanda', 'in port')
          : '${formatNumber(record.distanceNm)} ${context.tr('deniz mili', 'nm')}',
      if (cii != null && cii.plausible)
        context.tr(
          '${cii.score} puan (${cii.grade.label})',
          '${cii.score} points (${cii.grade.label})',
        ),
    ];
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => _edit(record),
        title: Text(
          formatDate(record.date),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          details.join(' · '),
          style: const TextStyle(color: mutedText),
        ),
        trailing: IconButton(
          onPressed: () => _delete(record),
          icon: const Icon(Icons.delete_outline),
          tooltip: context.tr('Kaydı sil', 'Delete record'),
        ),
      ),
    );
  }
}
