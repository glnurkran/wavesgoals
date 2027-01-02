import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../services/emissions.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'app_card.dart';

Color gradeColor(CiiGrade grade) => switch (grade) {
  CiiGrade.a => const Color(0xFF66BB6A),
  CiiGrade.b => const Color(0xFFAED581),
  CiiGrade.c => const Color(0xFFFFD54F),
  CiiGrade.d => const Color(0xFFFFB74D),
  CiiGrade.e => const Color(0xFFE57373),
};

/// Yıllık sınıf: büyük harf, puan ve geminin A–E çubuğundaki yeri.
class ClassCard extends StatelessWidget {
  final CiiResult cii;

  /// "2026 yıllık sınıf, 74 gün" gibi kısa açıklama.
  final Widget caption;

  const ClassCard({super.key, required this.cii, required this.caption});

  @override
  Widget build(BuildContext context) {
    final grade = cii.grade;
    final difference = (cii.attained / cii.required - 1) * 100;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 76, minHeight: 76),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: gradeColor(grade),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  grade.label,
                  style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                        '${grade.description} · ${cii.score} puan',
                        '${grade.description} · ${cii.score} points',
                      ),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    caption,
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _GradeBar(cii: cii),
          const SizedBox(height: 10),
          Text(
            context.tr(
              'Gereken karbon yoğunluğundan ${formatPercent(difference.abs(), decimals: 1)} ${difference > 0 ? 'yüksek' : 'düşük'}',
              '${formatPercent(difference.abs(), decimals: 1)} ${difference > 0 ? 'above' : 'below'} the required carbon intensity',
            ),
            style: const TextStyle(color: mutedText),
          ),
        ],
      ),
    );
  }
}

/// Sınıf genişlikleri gemi türünün gerçek sınırlarıyla orantılıdır.
class _GradeBar extends StatelessWidget {
  final CiiResult cii;
  const _GradeBar({required this.cii});

  @override
  Widget build(BuildContext context) {
    final low = cii.bounds.first - 0.25;
    final high = cii.bounds.last + 0.25;
    final edges = [low, ...cii.bounds, high];
    final position = ((cii.attained / cii.required - low) / (high - low)).clamp(
      0.0,
      1.0,
    );
    return ExcludeSemantics(
      child: Column(
        children: [
          Align(
            alignment: Alignment(position * 2 - 1, 0),
            child: const Icon(Icons.arrow_drop_down, size: 24),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                for (final grade in CiiGrade.values)
                  Expanded(
                    flex: ((edges[grade.index + 1] - edges[grade.index]) * 1000)
                        .round(),
                    child: Container(
                      color: gradeColor(grade),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      alignment: Alignment.center,
                      child: Text(
                        grade.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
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
