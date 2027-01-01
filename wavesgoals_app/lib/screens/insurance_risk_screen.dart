import 'package:flutter/material.dart';

class InsuranceRiskScreen extends StatefulWidget {
  const InsuranceRiskScreen({super.key});

  @override
  State<InsuranceRiskScreen> createState() => _InsuranceRiskScreenState();
}

class _InsuranceRiskScreenState extends State<InsuranceRiskScreen> {
  // --- DINAMIK DEĞİŞKENLER ---
  String securityLevel = "Gelişmiş";
  double safetyScore = 98.4;
  double personnelTraining = 0.95;
  double infrastructure = 0.90;
  double emergencyProtocol = 0.92;

  // --- HESAPLAMA MOTORU ---
  void _updateRiskMetrics(String? newValue) {
    if (newValue == null) return;

    setState(() {
      securityLevel = newValue;
      if (newValue == "Temel") {
        safetyScore = 82.5;
        personnelTraining = 0.75;
        infrastructure = 0.80;
        emergencyProtocol = 0.70;
      } else if (newValue == "Gelişmiş") {
        safetyScore = 94.2;
        personnelTraining = 0.92;
        infrastructure = 0.88;
        emergencyProtocol = 0.90;
      } else if (newValue == "Maksimum (AI Destekli)") {
        safetyScore = 99.1;
        personnelTraining = 0.98;
        infrastructure = 0.96;
        emergencyProtocol = 0.99;
      }
    });
  }

  // --- RAPOR GÖNDERME FONKSİYONU ---
  void _sendReport() {
    showDialog(
      context: context,
      barrierDismissible: false,
      // Geri tuşu yükleme penceresini kapatırsa aşağıdaki pop() ekranı kapatır.
      builder: (context) => const PopScope(
        canPop: false,
        child: Center(
          child: CircularProgressIndicator(color: Colors.blueAccent),
        ),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.pop(context); // Yükleme kapansın
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Risk Analiz Raporu P&I Sigorta Kulübüne Güvenli Şekilde İletildi! ($safetyScore)"),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F9),
      appBar: AppBar(
        title: const Text("P&I Sigorta Risk Analizi", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.shield, size: 80, color: Color(0xFF1B263B)),
            const SizedBox(height: 15),
            const Text("Metanol Operasyonel Güvenlik Skoru", style: TextStyle(fontSize: 16, color: Colors.blueGrey)),
            Text(
              "%$safetyScore",
              style: const TextStyle(fontSize: 54, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 30),

            // GÜVENLİK MODU SEÇİMİ (YENİ EKLEDİK)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.blue.withOpacity(0.2)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: securityLevel,
                  isExpanded: true,
                  items: ["Temel", "Gelişmiş", "Maksimum (AI Destekli)"]
                      .map((String value) => DropdownMenuItem<String>(value: value, child: Text(value)))
                      .toList(),
                  onChanged: _updateRiskMetrics,
                ),
              ),
            ),

            const SizedBox(height: 30),

            // DİNAMİK BARLAR
            _buildSafetyBar("Personel Eğitimi", personnelTraining),
            _buildSafetyBar("Sızıntı Önleme Altyapısı", infrastructure),
            _buildSafetyBar("Acil Müdahale Protokolü", emergencyProtocol),

            const SizedBox(height: 50),

            // AKTİF BUTON
            ElevatedButton(
              onPressed: _sendReport, // FONKSİYONA BAĞLANDI
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1B263B),
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              child: const Text("Sigortacıya Rapor Gönder", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // --- ÖZEL BAR WIDGETI ---
  Widget _buildSafetyBar(String title, double value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 10,
              backgroundColor: Colors.grey[300],
              color: value > 0.90 ? Colors.green : Colors.orange,
            ),
          ),
        ],
      ),
    );
  }
}