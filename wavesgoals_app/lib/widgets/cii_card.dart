import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../services/emissions.dart';
import '../theme.dart';
import '../utils/format.dart';

Color gradeColor(CiiGrade grade) => switch (grade) {
  CiiGrade.a => const Color(0xFF2ECC71),
  CiiGrade.b => Colors.lightGreenAccent,
  CiiGrade.c => Colors.amber,
  CiiGrade.d => Colors.orangeAccent,
  CiiGrade.e => Colors.redAccent,
};

/// Karbon yoğunluğunu o yıl gereken değerle ve A–E sınıflarıyla gösterir.
class CiiCard extends StatelessWidget {
  final String title;
  final CiiResult cii;

  /// Hesabın neye dayandığını ve sınırlarını anlatan küçük yazı.
  final String note;

  const CiiCard({
    super.key,
    required this.title,
    required this.cii,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    final difference = (cii.attained / cii.required - 1) * 100;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final grade in CiiGrade.values)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: grade == cii.grade
                          ? gradeColor(grade)
                          : Colors.blueGrey[50],
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      grade.label,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: grade == cii.grade ? Colors.black87 : mutedText,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            context.tr(
              "Geminiz: ${formatNumber(cii.attained, decimals: 2)}",
              "Your ship: ${formatNumber(cii.attained, decimals: 2)}",
            ),
          ),
          Text(
            context.tr(
              "Gereken: ${formatNumber(cii.required, decimals: 2)}",
              "Required: ${formatNumber(cii.required, decimals: 2)}",
            ),
          ),
          Text(
            context.tr(
              "Gerekenden ${formatPercent(difference.abs(), decimals: 1)} ${difference > 0 ? 'yüksek' : 'düşük'}",
              "${formatPercent(difference.abs(), decimals: 1)} ${difference > 0 ? 'above' : 'below'} required",
            ),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(note, style: const TextStyle(fontSize: 12, color: mutedText)),
        ],
      ),
    );
  }
}
