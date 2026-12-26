import 'package:flutter/material.dart';

class PortIncentivesScreen extends StatelessWidget {
  const PortIncentivesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Yeşil Liman Avantajları")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildPortCard("Rotterdam", "MIS ≥ 80", "%15 İndirim", "Öncelikli Yanaşma (Green Lane)"),
          _buildPortCard("Singapur", "MIS ≥ 75", "%10 İndirim", "Limanda Ücretsiz Tatlı Su"),
          _buildPortCard("İstanbul (Ambarlı)", "MIS ≥ 85", "%20 İndirim", "Atık Alım Muafiyeti"),
        ],
      ),
    );
  }

  Widget _buildPortCard(String name, String req, String discount, String perk) {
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
            Text("Gereksinim: $req", style: const TextStyle(color: Colors.blueGrey)),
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