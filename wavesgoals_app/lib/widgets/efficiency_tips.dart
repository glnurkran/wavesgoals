import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/daily_record.dart';
import '../models/user_session.dart';
import '../services/emissions.dart';
import '../theme.dart';
import '../utils/format.dart';

/// Özette gösterilen tek öneri: hızı %10 azaltmanın o güne etkisi.
String speedTip(DailyRecord record, CiiResult cii) {
  const eco = SpeedStrategy.eco;
  final session = UserSession();
  final grade = cii.grade;
  final slower = cii.gradeAt(eco.fuelFactor);
  final tons = record.fuelTons * (1 - eco.fuelFactor);
  final saving = session.shipType?.etsApplies(session.capacity) ?? true
      ? etsCost(
          record.ghg * (1 - eco.fuelFactor),
          VoyageScope.insideEu,
          record.date.year,
          session.carbonPrice,
        )
      : null;
  final amount = formatNumber(tons, decimals: 1);
  final change = slower == grade
      ? ''
      : tr(
          ', günlük sınıf ${grade.label} → ${slower.label}',
          ', daily class ${grade.label} → ${slower.label}',
        );
  final money = saving == null ? '' : formatNumber(saving);
  return tr(
    'Hız %10 azaltılırsa: günde $amount ton yakıt'
        '${saving == null ? '' : ' ve $money €'} tasarruf$change',
    '10% slower: saves $amount t of fuel'
        '${saving == null ? '' : ' and €$money'} a day$change',
  );
}

/// Hesaptan çıkan, rakamlı öneriler. Aynı mesafenin gidildiği varsayılır.
class EfficiencyTips extends StatelessWidget {
  final CiiResult cii;
  final double fuelTons;

  /// Ton yakıt başına EU ETS maliyeti (€); kapsam dışıysa null.
  final double? etsPerTon;

  const EfficiencyTips({
    super.key,
    required this.cii,
    required this.fuelTons,
    required this.etsPerTon,
  });

  /// Yukarı yuvarlanır; yazılan kadar azaltınca hedefe gerçekten ulaşılır.
  String _tons(double tons) =>
      formatNumber((tons * 10 - 1e-6).ceil() / 10, decimals: 1);

  String _saving(BuildContext context, double tons) => etsPerTon == null
      ? ''
      : context.tr(
          ' EU ETS maliyeti ${formatNumber(tons * etsPerTon!)} € düşer.',
          ' EU ETS cost falls by €${formatNumber(tons * etsPerTon!)}.',
        );

  @override
  Widget build(BuildContext context) {
    final grade = cii.grade;
    if (grade == CiiGrade.a) {
      return Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.green.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.tr(
                  "Gemi en iyi sınıfta (A).",
                  "The ship is in the best class (A).",
                ),
                style: const TextStyle(color: successText),
              ),
            ),
          ],
        ),
      );
    }

    // Uygun olmayan gemide hedef C, uygun olanda bir üst sınıftır.
    final target = grade.compliant
        ? CiiGrade.values[grade.index - 1]
        : CiiGrade.c;
    final reduction = cii.reductionFor(target);
    final neededTons = fuelTons * reduction;

    const eco = SpeedStrategy.eco;
    final slowerTons = fuelTons * (1 - eco.fuelFactor);
    final slowerGrade = cii.gradeAt(eco.fuelFactor);
    final longer = (eco.durationFactor - 1) * 100;

    final tips = <(IconData, String)>[
      (
        Icons.flag_outlined,
        context.tr(
          '${target.label} sınıfı için yakıtı en az ${_tons(neededTons)} ton (${formatPercent(reduction * 100, decimals: 1)}) azaltın.${_saving(context, neededTons)}',
          'For class ${target.label}, cut fuel by at least ${_tons(neededTons)} t (${formatPercent(reduction * 100, decimals: 1)}).${_saving(context, neededTons)}',
        ),
      ),
      (
        Icons.speed,
        context.tr(
          "Hızı %10 azaltırsanız yakıt yaklaşık ${formatNumber(slowerTons, decimals: 1)} ton azalır; "
              "${slowerGrade == grade ? 'sınıf ${grade.label} olarak kalır' : 'sınıf ${grade.label} → ${slowerGrade.label} olur'}, "
              "sefer ${formatPercent(longer)} uzar.${_saving(context, slowerTons)}",
          "Sailing 10% slower cuts fuel by about ${formatNumber(slowerTons, decimals: 1)} t; "
              "the class ${slowerGrade == grade ? 'stays ${grade.label}' : 'goes ${grade.label} → ${slowerGrade.label}'} "
              "and the voyage takes ${formatPercent(longer)} longer.${_saving(context, slowerTons)}",
        ),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr("Verimlilik Önerileri", "Efficiency Tips"),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFFBF360C),
            ),
          ),
          for (final (icon, text) in tips)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: const Color(0xFFBF360C), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(text, style: const TextStyle(fontSize: 13)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
