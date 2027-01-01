import 'package:flutter/material.dart';

class PortIncentivesScreen extends StatelessWidget {
  /// Dashboard'da hesaplanan skor; hesaplanmadıysa null.
  final int? score;

  const PortIncentivesScreen({super.key, this.score});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Yeşil Liman Avantajları")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            score == null
                ? "Skorunuz henüz hesaplanmadı; uygunluk gösterilemiyor."
                : "Güncel skorunuz: $score / 100",
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            "Liman koşulları örnek veridir, resmi tarife değildir.",
            style: TextStyle(color: Colors.blueGrey, fontSize: 12),
          ),
          const SizedBox(height: 16),
          _buildPortCard("Rotterdam", 80, "%15 İndirim", "Öncelikli Yanaşma (Green Lane)"),
          _buildPortCard("Singapur", 75, "%10 İndirim", "Limanda Ücretsiz Tatlı Su"),
          _buildPortCard("İstanbul (Ambarlı)", 85, "%20 İndirim", "Atık Alım Muafiyeti"),
        ],
      ),
    );
  }

  Widget _buildPortCard(String name, int minScore, String discount, String perk) {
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
                Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.green[100], borderRadius: BorderRadius.circular(8)),
                  child: Text(discount, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                )
              ],
            ),
            const Divider(),
            Text("Gereksinim: MIS ≥ $minScore", style: const TextStyle(color: Colors.blueGrey)),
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
                  Text(
                    score! >= minScore
                        ? "Koşulu sağlıyorsunuz"
                        : "${minScore - score!} puan eksik",
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.star, color: Colors.orange, size: 18),
                const SizedBox(width: 8),
                Text(perk, style: const TextStyle(fontStyle: FontStyle.italic)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}