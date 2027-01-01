import 'package:flutter/material.dart';
import '../l10n/app_language.dart';
import '../widgets/content_width.dart';
import '../theme.dart';

class PortIncentivesScreen extends StatelessWidget {
  /// Ana ekranda hesaplanan skor; hesaplanmadıysa null.
  final int? score;

  const PortIncentivesScreen({super.key, this.score});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr("Yeşil Liman Avantajları", "Green Port Incentives"),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                score == null
                    ? context.tr(
                        "Skorunuz henüz hesaplanmadı; uygunluk gösterilemiyor.",
                        "Your score has not been calculated yet, so eligibility cannot be shown.",
                      )
                    : context.tr(
                        "Güncel skorunuz: $score / 100",
                        "Your current score: $score / 100",
                      ),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr(
                  "Liman koşulları örnek veridir, resmi tarife değildir.",
                  "Port terms are sample data, not an official tariff.",
                ),
                style: TextStyle(color: mutedText, fontSize: 12),
              ),
              const SizedBox(height: 16),
              _buildPortCard(
                context,
                "Rotterdam",
                80,
                context.tr('%15 İndirim', '15% Discount'),
                context.tr("Öncelikli Yanaşma", "Priority Berthing"),
              ),
              _buildPortCard(
                context,
                context.tr("Singapur", "Singapore"),
                75,
                context.tr('%10 İndirim', '10% Discount'),
                context.tr(
                  "Limanda Ücretsiz Tatlı Su",
                  "Free Fresh Water in Port",
                ),
              ),
              _buildPortCard(
                context,
                "İstanbul (Ambarlı)",
                85,
                context.tr('%20 İndirim', '20% Discount'),
                context.tr("Atık Alım Muafiyeti", "Waste Reception Fee Waiver"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPortCard(
    BuildContext context,
    String name,
    int minScore,
    String discount,
    String perk,
  ) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.green[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    discount,
                    style: const TextStyle(
                      color: successText,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(),
            Text(
              context.tr(
                "Gereksinim: skor ≥ $minScore",
                "Requirement: score ≥ $minScore",
              ),
              style: const TextStyle(color: mutedText),
            ),
            if (score != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    score! >= minScore ? Icons.check_circle : Icons.cancel,
                    color: score! >= minScore ? Colors.green : Colors.redAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      score! >= minScore
                          ? context.tr(
                              "Koşulu sağlıyorsunuz",
                              "You meet the requirement",
                            )
                          : context.tr(
                              "${minScore - score!} puan eksik",
                              "${minScore - score!} points short",
                            ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.star, color: Colors.orange, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    perk,
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
