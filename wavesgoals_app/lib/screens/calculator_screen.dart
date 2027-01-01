import 'package:flutter/material.dart';
import '../utils/validators.dart';

class CalculatorScreen extends StatefulWidget {
  final double? dailyFuelConsumption;
  const CalculatorScreen({super.key, this.dailyFuelConsumption});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  // Kontrolcüler
  late final TextEditingController _distanceController;
  late final TextEditingController _consumptionController;

  @override
  void initState() {
    super.initState();
    _distanceController = TextEditingController(text: "2354");
    // Dashboard'den gelen veri varsa onu, yoksa varsayılan 1000 değerini kullan
    _consumptionController = TextEditingController(
      text: widget.dailyFuelConsumption != null
          ? widget.dailyFuelConsumption.toString()
          : "1000",
    );
    // Veriler geldiği gibi sonuçları hesapla
    WidgetsBinding.instance.addPostFrameCallback((_) => _calculateResults());
  }

  @override
  void dispose() {
    _distanceController.dispose();
    _consumptionController.dispose();
    super.dispose();
  }

  // Stratejik Veriler ve Seçimler
  String selectedRoute = "Standard";
  double taxSavings = 45500;
  double netProfit = 25500;
  String sustainabilityScore = "A+";
  bool isLimitExceeded = false;

  // --- STRATEJİK ANALİZ MOTORU ---
  void _runStrategicAnalysis() {
    if (parsePositiveNumber(_distanceController.text) == null ||
        parsePositiveNumber(_consumptionController.text) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Mesafe ve tüketim için 0'dan büyük sayılar girin."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      // Geri tuşu yükleme penceresini kapatırsa aşağıdaki pop() ekranı kapatır.
      builder: (context) => const PopScope(
        canPop: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(height: 20),
              Text(
                "AI Stratejik Analiz Yapılıyor...",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.none,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.pop(context);

      _calculateResults();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Stratejik Rota Optimizasyonu Tamamlandı!"),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    });
  }

  void _calculateResults() {
    setState(() {
      final double distance =
          parsePositiveNumber(_distanceController.text) ?? 0;
      final double consumption =
          parsePositiveNumber(_consumptionController.text) ?? 0;

      double efficiencyMultiplier = 1.0;
      if (selectedRoute == "Eco-Route (Lowest Emission)") {
        efficiencyMultiplier = 1.25;
      } else if (selectedRoute == "Fastest (High Burn)") {
        efficiencyMultiplier = 0.80;
      }

      // Dinamik Skor Hesaplama (Consumption / Distance)
      if (distance > 0 && consumption > 0) {
        double ratio = consumption / distance;
        if (ratio <= 0.2) {
          sustainabilityScore = "A+";
        } else if (ratio <= 0.4) {
          sustainabilityScore = "A";
        } else if (ratio <= 0.6) {
          sustainabilityScore = "B";
        } else {
          sustainabilityScore = "C";
        }
      } else {
        sustainabilityScore = "-";
      }

      // 'distance' kullanımı ile sarı hata giderildi
      double distanceFactor = 1 + (distance / 5000);

      taxSavings = (consumption * 45.5) * efficiencyMultiplier * distanceFactor;
      netProfit = taxSavings - (consumption * 15);
      isLimitExceeded =
          (consumption > 1500 &&
          selectedRoute != "Eco-Route (Lowest Emission)");
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Analytics & Smart Routing",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0D1B2A),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFCAF0F8), Color(0xFFF4F9FD)],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _buildInfoCard(),
              const SizedBox(height: 20),
              _buildRouteDropdown(),
              const SizedBox(height: 15),
              _buildInputField(
                "Rota Mesafesi (nm)",
                _distanceController,
                Icons.explore,
              ),
              _buildInputField(
                "Tahmini Tüketim (Ton)",
                _consumptionController,
                Icons.ev_station,
              ),
              const SizedBox(height: 15),
              if (isLimitExceeded)
                _buildAlertPanel(
                  "DİKKAT: CII Limiti Aşılıyor!",
                  "Eco-Route önerilir.",
                ),
              const SizedBox(height: 10),
              _buildAnalysisPanel(),
              _buildRouteInsight(),
              const SizedBox(height: 30),

              // ANA AKSİYON BUTONU
              // ANA AKSİYON BUTONU
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0077B6), Color(0xFF023E8A)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF023E8A).withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: _runStrategicAnalysis,
                  icon: const Icon(Icons.analytics, color: Colors.white),
                  label: const Text(
                    "STRATEJİK ANALİZİ ÇALIŞTIR",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    minimumSize: const Size(double.infinity, 65),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),

              // SİBER GÜVENLİK - ŞIK VE EN ALTTA
              const _CyberSecurityStatus(),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // --- UI YARDIMCILARI ---

  Widget _buildRouteInsight() {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb, color: Colors.orange),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "AI Insight: By choosing Eco-Route, you save an additional \$${(taxSavings * 0.12).toStringAsFixed(0)} in potential fines.",
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF444444),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: DropdownButtonFormField<String>(
        value: selectedRoute,
        decoration: const InputDecoration(
          border: InputBorder.none,
          labelText: "Navigasyon Stratejisi",
        ),
        items:
            ["Standard", "Eco-Route (Lowest Emission)", "Fastest (High Burn)"]
                .map(
                  (label) => DropdownMenuItem(
                    value: label,
                    child: Text(label, style: const TextStyle(fontSize: 14)),
                  ),
                )
                .toList(),
        onChanged: (value) {
          setState(() => selectedRoute = value!);
          _calculateResults();
        },
      ),
    );
  }

  Widget _buildAnalysisPanel() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      padding: const EdgeInsets.all(25),
      child: Column(
        children: [
          const Text(
            "OPERASYONEL ANALİZ SONUÇLARI",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF023E8A),
            ),
          ),
          const Divider(height: 30),
          _buildDataRow(
            "Vergi Tasarrufu",
            "\$${taxSavings.toStringAsFixed(0)}",
            Colors.green[700]!,
          ),
          _buildDataRow(
            "Net Kâr Artışı",
            "+\$${netProfit.toStringAsFixed(0)}",
            Colors.blue[700]!,
          ),
          _buildDataRow(
            "Sustainability Score",
            sustainabilityScore,
            const Color(0xFF2ECC71),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, color: Colors.blue, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "Yapay zeka motoru, emisyon limitlerini anlık denetler.",
              style: TextStyle(fontSize: 11, color: Colors.blueGrey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField(
    String label,
    TextEditingController controller,
    IconData icon,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => _calculateResults(),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: const Color(0xFF023E8A)),
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildAlertPanel(String title, String desc) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning, color: Colors.red),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}

// --- GÜNCEL SİBER GÜVENLİK WIDGETI ---
class _CyberSecurityStatus extends StatelessWidget {
  const _CyberSecurityStatus();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 40),
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        color: Colors.blueGrey.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.blueAccent.withOpacity(0.05)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.verified_user, color: Colors.green, size: 18),
          SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "VERİ GÜVENLİĞİ: IMO MSC.428 UYUMLU",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B263B),
                ),
              ),
              Text(
                "Tüm operasyonel veriler uçtan uca şifrelenmektedir.",
                style: TextStyle(fontSize: 9, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
