import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/account_store.dart';
import '../services/risk_report_pdf.dart';
import '../utils/format.dart';
import '../widgets/content_width.dart';

class InsuranceRiskScreen extends StatefulWidget {
  const InsuranceRiskScreen({super.key});

  @override
  State<InsuranceRiskScreen> createState() => _InsuranceRiskScreenState();
}

class _InsuranceRiskScreenState extends State<InsuranceRiskScreen> {
  final Set<Bilingual> _checked = {
    for (final item in riskChecklist.values.expand((items) => items))
      if (UserSession().completedChecks.contains(item.$1)) item,
  };

  void _toggle(Bilingual item, bool selected) {
    setState(() => selected ? _checked.add(item) : _checked.remove(item));
    UserSession().completedChecks = {for (final item in _checked) item.$1};
    AccountStore.save();
  }

  Future<void> _shareReport() async {
    final session = UserSession();
    final bytes = await buildRiskReportPdf(
      shipName: session.shipName ?? context.tr('Belirtilmedi', 'Not specified'),
      imoNumber:
          session.imoNumber ?? context.tr('Belirtilmedi', 'Not specified'),
      checked: _checked,
      date: DateTime.now(),
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: tr(
        'wavesgoals_guvenlik_raporu.pdf',
        'wavesgoals_safety_report.pdf',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F9),
      appBar: AppBar(
        title: Text(
          context.tr("P&I Güvenlik Değerlendirmesi", "P&I Safety Assessment"),
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ContentWidth(
          child: Column(
            children: [
              Text(
                context.tr(
                  "Tamamlanan güvenlik maddeleri",
                  "Completed safety items",
                ),
                style: TextStyle(fontSize: 16, color: Colors.blueGrey),
              ),
              Text(
                formatPercent(riskScore(_checked).toDouble()),
                style: const TextStyle(
                  fontSize: 54,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              Text(
                context.tr(
                  "Gemide gerçekten tamamlanan maddeleri işaretleyin. Sonuç sizin "
                      "beyanınıza dayanır, sigorta değerlendirmesi değildir.",
                  "Tick only the items actually completed on board. The result is based on your own declaration and is not an insurance assessment.",
                ),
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
                label: Text(
                  context.tr("PDF Raporu Oluştur", "Create PDF Report"),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr(
                  "Uygulama raporu kimseye göndermez; sigortacınıza siz iletirsiniz.",
                  "The app does not send the report to anyone; you share it with your insurer yourself.",
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.blueGrey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(Bilingual title, List<Bilingual> items) {
    final value = items.where(_checked.contains).length / items.length;
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              trPair(title),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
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
                title: Text(trPair(item), style: const TextStyle(fontSize: 14)),
                value: _checked.contains(item),
                onChanged: (selected) => _toggle(item, selected!),
              ),
          ],
        ),
      ),
    );
  }
}
