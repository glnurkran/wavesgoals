import '../l10n/app_language.dart';
import '../models/daily_record.dart';
import '../models/user_session.dart';
import '../utils/format.dart';
import 'emissions.dart';

/// Bir günün sonuçlarının nasıl bulunduğu: başlık ve rakamlı formül.
/// Ekranda ve günlük raporda aynı adımlar yazar.
List<(String, String)> calculationSteps(DailyRecord record) {
  String number(double value, [int decimals = 2]) =>
      formatNumber(value, decimals: decimals);
  final session = UserSession();
  final type = session.shipType;
  final year = record.date.year;
  final ton = tr('ton', 't');
  final fuel = '${number(record.fuelTons)} $ton ${record.fuel.name}';
  final cii = session.recordCii(record);

  return [
    (
      tr('CO₂ emisyonu', 'CO₂ emissions'),
      '$fuel × ${number(record.fuel.co2Factor, 3)} = ${number(record.co2)} $ton',
    ),
    if (type?.etsApplies(session.capacity) ?? true) ...[
      (
        tr(
          'Metan ve azot oksit dahil (CO₂ eşdeğeri)',
          'Including methane and nitrous oxide (CO₂ equivalent)',
        ),
        '$fuel × ${number(record.ghg / record.fuelTons, 3)} = ${number(record.ghg)} $ton',
      ),
      (
        tr('EU ETS maliyeti', 'EU ETS cost'),
        '${number(record.ghg)} $ton × ${formatPercent(etsPhaseIn(year) * 100)} × '
            '${number(session.carbonPrice, 0)} € = '
            '${number(etsCost(record.ghg, VoyageScope.insideEu, year, session.carbonPrice), 0)} €',
      ),
    ],
    if (cii != null) ...[
      (
        tr('Geminin CII değeri', 'Attained CII'),
        '${number(record.co2)} $ton × ${number(1000000, 0)} ÷ '
            '(${number(session.capacity!, 0)} ${type!.capacityUnit} × '
            '${number(record.distanceNm, 0)}) = ${number(cii.attained)}',
      ),
      (
        tr('Gereken CII ($year)', 'Required CII ($year)'),
        '${number(cii.reference)} × (1 − ${formatPercent(ciiReductionPercent(year), decimals: 3)}) = ${number(cii.required)}',
      ),
      (
        tr(
          'Sınıf: gemi ÷ gereken = ${number(cii.attained / cii.required)}',
          'Class: attained ÷ required = ${number(cii.attained / cii.required)}',
        ),
        [
          for (final (index, bound) in cii.bounds.indexed)
            '${CiiGrade.values[index].label} ≤ ${number(bound)}',
        ].join(' · '),
      ),
    ],
  ];
}

/// EU ETS tutarlarının dayandığı varsayımlar.
String etsAssumption() {
  final price = formatNumber(UserSession().carbonPrice);
  return tr(
    'EU ETS maliyeti, seferlerin AB limanları arasında olduğunu ve ton başına $price € karbon fiyatını varsayar; metan ve azot oksit dahildir. 5.000 GT altındaki gemiler kapsam dışıdır.',
    'EU ETS cost assumes voyages between EU ports and a carbon price of €$price per tonne; methane and nitrous oxide are included. Ships under 5,000 GT are out of scope.',
  );
}
