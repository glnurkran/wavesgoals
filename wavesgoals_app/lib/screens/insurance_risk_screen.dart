import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../models/user_session.dart';
import '../services/risk_report_pdf.dart';

class InsuranceRiskScreen extends StatefulWidget {
  const InsuranceRiskScreen({super.key});

  @override
  State<InsuranceRiskScreen> createState() => _InsuranceRiskScreenState();
}

class _InsuranceRiskScreenState extends State<InsuranceRiskScreen> {
  final Set<String> _checked = {};

  Future<void> _shareReport() async {
    final session = UserSession();
    final bytes = await buildRiskReportPdf(
      shipName: session.shipName ?? 'Belirtilmedi',
      imoNumber: session.imoNumber ?? 'Belirtilmedi',
      checked: _checked,
      date: DateTime.now(),
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'wavesgoals_guvenlik_raporu.pdf',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F9),
      appBar: AppBar(
        title: const Text(
          "P&I Güvenlik Değerlendirmesi",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              "Tamamlanan güvenlik maddeleri",
              style: TextStyle(fontSize: 16, color: Colors.blueGrey),
            ),
            Text(
              "%${riskScore(_checked)}",
              style: const TextStyle(
                fontSize: 54,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const Text(
              "Gemide gerçekten tamamlanan maddeleri işaretleyin. Sonuç sizin "
              "beyanınıza dayanır, sigorta değerlendirmesi değildir.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.blueGrey),
            ),
            const SizedBox(height: 20),
            for (final MapEntry(key: title, value: items)
                in riskChecklist.entries)
              _buildSection(title, items),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _shareReport,
              icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1B263B),
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              label: const Text(
                "PDF Raporu Oluştur",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Uygulama raporu kimseye göndermez; sigortacınıza siz iletirsiniz.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.blueGrey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<String> items) {
    final value = items.where(_checked.contains).length / items.length;
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: value,
              minHeight: 10,
              borderRadius: BorderRadius.circular(10),
              backgroundColor: Colors.grey[300],
              color: value == 1 ? Colors.green : Colors.orange,
            ),
            for (final item in items)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(item, style: const TextStyle(fontSize: 14)),
                value: _checked.contains(item),
                onChanged: (selected) => setState(
                  () => selected! ? _checked.add(item) : _checked.remove(item),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
