import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'app_card.dart';

/// Merak eden için: emisyonun denize etkisi ve geçerli kurallar.
/// Dörtte bir oranı: Global Carbon Budget 2024 (2014–2023 için %26).
class OceanAndRulesCard extends StatelessWidget {
  /// Son kaydın CO₂'si (ton).
  final double co2;
  const OceanAndRulesCard({super.key, required this.co2});

  @override
  Widget build(BuildContext context) => DetailsCard(
    icon: Icons.waves,
    title: context.tr('Deniz ve kurallar', 'Ocean and rules'),
    children: [
      Text(
        context.tr(
          'Okyanuslar, insan kaynaklı CO₂\'nin yaklaşık dörtte birini emer. Son kaydın payı: ${formatNumber(co2 / 4, decimals: 1)} ton.',
          'Oceans absorb about a quarter of human-made CO₂. Share of the latest record: ${formatNumber(co2 / 4, decimals: 1)} t.',
        ),
      ),
      const SizedBox(height: 16),
      _buildNewsItem(
        Icons.euro,
        "EU ETS",
        context.tr(
          "Denizcilik 2024'ten beri AB emisyon ticaret sisteminde. 2026'dan itibaren kapsamdaki emisyonun tamamı için ödeme gerekiyor; metan ve azot oksit de sayılıyor.",
          "Shipping has been in the EU emissions trading system since 2024. From 2026, all emissions in scope must be paid for, including methane and nitrous oxide.",
        ),
      ),
      _buildNewsItem(
        Icons.speed,
        "CII",
        context.tr(
          "IMO'nun karbon yoğunluğu azaltım oranı 2027 için %13,625, 2030 için %21,5.",
          "The IMO carbon intensity reduction factor is 13.625% for 2027 and 21.5% for 2030.",
        ),
      ),
      _buildNewsItem(
        Icons.local_gas_station,
        "FuelEU Maritime",
        context.tr(
          "2025'ten beri AB limanlarına uğrayan 5.000 GT üzeri gemilerin yakıtına sera gazı yoğunluğu sınırı uygulanıyor.",
          "Since 2025, ships above 5,000 GT calling at EU ports face a limit on the greenhouse gas intensity of their fuel.",
        ),
      ),
    ],
  );

  Widget _buildNewsItem(IconData icon, String title, String subtitle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9), // Açık gri/mavi tonu
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, color: const Color(0xFF0D1B2A), size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: accentText,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF4B5563),
                    fontSize: 13,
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
