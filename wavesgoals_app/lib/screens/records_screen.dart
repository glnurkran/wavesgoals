import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/daily_record.dart';
import '../models/user_session.dart';
import '../services/account_store.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/content_width.dart';
import '../widgets/home_app_bar.dart';
import '../widgets/record_dialog.dart';

/// Günlük yakıt ve mesafe kayıtları: ekleme, düzenleme ve silme.
class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  Future<void> _edit([DailyRecord? record]) async {
    final saved = await showRecordDialog(context, record: record);
    if (saved != null && mounted) setState(() {});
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
    // Her yıl kendi başlığının altında, en yeni gün üstte.
    final rows = <Object>[
      for (final year in session.recordYears) ...[
        session.yearSummary(year),
        ...session.yearSummary(year).records.reversed,
      ],
    ];

    return Scaffold(
      appBar: HomeAppBar(context.tr('Kayıtlar', 'Records')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        backgroundColor: const Color(0xFF023E8A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(context.tr('Kayıt Ekle', 'Add Record')),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: rows.isEmpty ? 1 : rows.length,
        itemBuilder: (context, index) => ContentWidth(
          maxWidth: 640,
          child: rows.isEmpty
              ? _buildEmpty()
              : switch (rows[index]) {
                  final YearSummary summary => _buildHeader(summary),
                  final row => _buildRecord(row as DailyRecord),
                },
        ),
      ),
    );
  }

  Widget _buildHeader(YearSummary summary) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${summary.year}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(
          context.tr(
            '${summary.records.length} gün, ${summary.portDays} limanda · '
                '${formatNumber(summary.distanceNm)} deniz mili',
            '${summary.records.length} days, ${summary.portDays} in port · '
                '${formatNumber(summary.distanceNm)} nm',
          ),
          style: const TextStyle(color: mutedText),
        ),
      ],
    ),
  );

  Widget _buildEmpty() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 60),
    child: Column(
      children: [
        const Icon(Icons.edit_calendar, size: 56, color: mutedText),
        const SizedBox(height: 16),
        Text(
          context.tr('Henüz kayıt yok', 'No records yet'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: mutedText),
        ),
      ],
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
