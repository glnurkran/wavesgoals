import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/daily_record.dart';
import '../models/user_session.dart';
import '../services/account_store.dart';
import '../services/emissions.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'number_controller.dart';

/// Günlük kayıt ekler veya düzenler, hesaba yazar ve bildirir. Vazgeçilirse
/// null döner.
Future<DailyRecord?> showRecordDialog(
  BuildContext context, {
  DailyRecord? record,
}) async {
  final saved = await showDialog<DailyRecord>(
    context: context,
    builder: (_) => _RecordDialog(record: record),
  );
  if (saved == null) return null;
  final session = UserSession();
  if (record != null) session.removeRecord(record.date);
  session.saveRecord(saved);
  AccountStore.save();
  if (context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            tr(
              '${formatDate(saved.date)} kaydedildi.',
              '${formatDate(saved.date)} saved.',
            ),
          ),
        ),
      );
  }
  return saved;
}

class _RecordDialog extends StatefulWidget {
  final DailyRecord? record;
  const _RecordDialog({this.record});

  @override
  State<_RecordDialog> createState() => _RecordDialogState();
}

class _RecordDialogState extends State<_RecordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _fuelController = NumberController(
    widget.record?.fuelTons ?? _firstValue(UserSession().dailyFuelTons),
  );
  late final _distanceController = NumberController(
    widget.record == null
        ? _firstValue(UserSession().dailyDistanceNm)
        : widget.record!.inPort
        ? null
        : widget.record!.distanceNm,
  );
  late DateTime _date = widget.record?.date ?? DateTime.now();
  late FuelType _fuel =
      widget.record?.fuel ?? UserSession().fuelType ?? FuelType.hfo;
  late bool _inPort = widget.record?.inPort ?? false;
  String? _error;

  @override
  void dispose() {
    _fuelController.dispose();
    _distanceController.dispose();
    super.dispose();
  }

  double? _firstValue(double? value) =>
      UserSession().records.isEmpty ? value : null;

  /// Kaydetmeden önce yazılan değerlerin sonucunu gösterir.
  Widget _buildPreview() {
    final fuelTons = _fuelController.number;
    final distance = _inPort ? 0.0 : _distanceController.number;
    if (fuelTons == null || distance == null) return const SizedBox.shrink();
    final record = DailyRecord(
      date: _date,
      fuel: _fuel,
      engine: widget.record?.engine ?? UserSession().lngEngine,
      fuelTons: fuelTons,
      distanceNm: distance,
    );
    final cii = UserSession().recordCii(record);
    final co2 = formatNumber(record.co2, decimals: 1);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        [
          context.tr('$co2 ton CO₂', '$co2 t CO₂'),
          if (cii != null && cii.plausible)
            context.tr(
              '${cii.score} puan (${cii.grade.label})',
              '${cii.score} points (${cii.grade.label})',
            ),
        ].join(' · '),
        style: const TextStyle(fontWeight: FontWeight.bold, color: accentText),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  String? _validate(NumberController controller, double limit) {
    final value = controller.number;
    if (value == null) {
      return context.tr(
        "0'dan büyük bir sayı girin",
        "Enter a number greater than 0",
      );
    }
    return value > limit
        ? context.tr(
            "Bir gün için en fazla ${formatNumber(limit)} olabilir",
            "Can be at most ${formatNumber(limit)} per day",
          )
        : null;
  }

  void _save() {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    final session = UserSession();
    final record = DailyRecord(
      date: _date,
      fuel: _fuel,
      engine: widget.record?.engine ?? session.lngEngine,
      fuelTons: _fuelController.number!,
      distanceNm: _inPort ? 0 : _distanceController.number!,
    );
    if (session.recordCii(record)?.plausible == false) {
      setState(
        () => _error = context.tr(
          "Yakıt ve mesafe birbiriyle uyumlu görünmüyor, değerleri kontrol edin.",
          "Fuel and distance do not seem to match, check the values.",
        ),
      );
      return;
    }
    Navigator.pop(context, record);
  }

  @override
  Widget build(BuildContext context) {
    final existing = UserSession().recordOn(_date);
    final overwrites = existing != null && existing.date != widget.record?.date;
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.record == null
            ? context.tr('Kayıt Ekle', 'Add Record')
            : context.tr('Kaydı Düzenle', 'Edit Record'),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(formatDate(_date)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
            if (overwrites)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  context.tr(
                    'Bu günün kaydı var; kaydederseniz yerine geçer.',
                    'This day already has a record; saving will replace it.',
                  ),
                  style: const TextStyle(fontSize: 12, color: mutedText),
                ),
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<FuelType>(
              isExpanded: true,
              initialValue: _fuel,
              decoration: InputDecoration(
                labelText: context.tr('Yakıt Türü', 'Fuel Type'),
              ),
              items: [
                for (final fuel in FuelType.values)
                  DropdownMenuItem(value: fuel, child: Text(fuel.name)),
              ],
              onChanged: (fuel) => setState(() => _fuel = fuel!),
            ),
            TextFormField(
              controller: _fuelController,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: context.tr('Yakıt (Ton)', 'Fuel (t)'),
                errorMaxLines: 2,
              ),
              validator: (_) => _validate(_fuelController, maxDailyFuelTons),
            ),
            if (!_inPort)
              TextFormField(
                controller: _distanceController,
                onChanged: (_) => setState(() {}),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: context.tr('Mesafe (Deniz Mili)', 'Distance (nm)'),
                  errorMaxLines: 2,
                ),
                validator: (_) =>
                    _validate(_distanceController, maxDailyDistanceNm),
              ),
            CheckboxListTile(
              value: _inPort,
              onChanged: (value) => setState(() => _inPort = value!),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                context.tr('Gemi bütün gün limandaydı', 'In port all day'),
              ),
            ),
            _buildPreview(),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: dangerText)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Vazgeç', 'Cancel')),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(context.tr('Kaydet', 'Save')),
        ),
      ],
    );
  }
}
