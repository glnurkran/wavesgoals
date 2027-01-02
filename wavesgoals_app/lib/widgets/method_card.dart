import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/emissions.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'app_card.dart';

/// Analizdeki sonuçların neye dayandığı. Resmi kural ile yaklaşık kabul
/// ayrı gösterilir; rakamlar seçili yakıt, kapsam ve yıldan gelir.
class MethodCard extends StatelessWidget {
  final FuelType fuel;
  final VoyageScope scope;

  const MethodCard({super.key, required this.fuel, required this.scope});

  @override
  Widget build(BuildContext context) {
    final session = UserSession();
    final year = DateTime.now().year;
    final ghg = etsGhgTons(fuel, 1, engine: session.lngEngine, year: year);
    String number(double value, int decimals) =>
        formatNumber(value, decimals: decimals);
    String percent(double value, [int decimals = 0]) =>
        formatPercent(value, decimals: decimals);

    final items = [
      (
        context.tr('CO₂ emisyonu', 'CO₂ emissions'),
        context.tr(
          '1 ton ${fuel.name} = ${number(fuel.co2Factor, 3)} ton CO₂',
          '1 t ${fuel.name} = ${number(fuel.co2Factor, 3)} t CO₂',
        ),
        fuel == FuelType.methanol ? 'IMO MEPC.308(73)' : 'IMO MEPC.391(81)',
        true,
      ),
      (
        context.tr('EU ETS maliyeti', 'EU ETS cost'),
        context.tr(
          '1 ton ${fuel.name} = ${number(ghg, 3)} ton CO₂e (metan ve azot oksit dahil); '
              '${scope.label}: ${percent(scope.share * 100)}; $year yükümlülüğü: ${percent(etsPhaseIn(year) * 100)}',
          '1 t ${fuel.name} = ${number(ghg, 3)} t CO₂e (incl. methane and nitrous oxide); '
              '${scope.label}: ${percent(scope.share * 100)}; $year obligation: ${percent(etsPhaseIn(year) * 100)}',
        ),
        context.tr('AB 2003/87/EC ve 2015/757', 'EU 2003/87/EC and 2015/757'),
        true,
      ),
      (
        context.tr('CII sınıfı', 'CII class'),
        context.tr(
          'CO₂ ÷ (kapasite × mesafe); $year azaltım oranı ${percent(ciiReductionPercent(year), 3)}. Resmi sınıf yıllık veriyle verilir.',
          'CO₂ ÷ (capacity × distance); $year reduction factor ${percent(ciiReductionPercent(year), 3)}. The official rating uses annual data.',
        ),
        'IMO MEPC.353(78), 354(78), 400(83)',
        true,
      ),
      (
        context.tr('Karbon fiyatı', 'Carbon price'),
        context.tr(
          'Ton başına ${number(session.carbonPrice, 0)} €; Profil ekranından değiştirilir',
          '€${number(session.carbonPrice, 0)} per tonne; can be changed in Profile',
        ),
        null,
        false,
      ),
      (
        context.tr('Hız ve yakıt', 'Speed and fuel'),
        context.tr(
          'Aynı mesafede yakıt, hızın karesiyle değişir: ${percent(10)} yavaş ≈ ${percent(19)} az yakıt',
          'At equal distance, fuel changes with the square of speed: ${percent(10)} slower ≈ ${percent(19)} less fuel',
        ),
        'IMO GreenVoyage2050',
        false,
      ),
      (
        context.tr('Yakıt kıyası', 'Fuel comparison'),
        context.tr(
          'Aynı enerjiyi veren miktarlar; motor verimi eşit kabul edilir',
          'Amounts giving equal energy; engine efficiency is taken as equal',
        ),
        context.tr('IMO ısıl değerleri', 'IMO heating values'),
        false,
      ),
    ];

    return DetailsCard(
      icon: Icons.fact_check_outlined,
      title: context.tr('Hesaplama esasları', 'Calculation basis'),
      children: [
        for (final (title, basis, source, official) in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: official
                            ? const Color(0xFFE8F5E9)
                            : const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        official
                            ? context.tr('Resmi kural', 'Official rule')
                            : context.tr('Kabul', 'Assumption'),
                        style: TextStyle(
                          fontSize: 12,
                          color: official
                              ? successText
                              : const Color(0xFF6D4C00),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(basis),
                if (source != null)
                  Text(
                    source,
                    style: const TextStyle(fontSize: 12, color: mutedText),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
