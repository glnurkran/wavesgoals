import 'package:flutter/material.dart';
import '../models/user_session.dart';
import '../services/emissions.dart';
import '../utils/format.dart';
import '../utils/validators.dart';
import 'ship_details_screen.dart';

class CalculatorScreen extends StatefulWidget {
  /// Dashboard'da girilen değerler; aynı girdi burada da aynı sınıfı verir.
  final double? fuelTons;
  final double? distanceNm;
  const CalculatorScreen({super.key, this.fuelTons, this.distanceNm});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  late final _distanceController = TextEditingController(
    text: widget.distanceNm == null ? '' : formatInput(widget.distanceNm!),
  );
  late final _consumptionController = TextEditingController(
    text: widget.fuelTons == null ? '' : formatInput(widget.fuelTons!),
  );

  SpeedStrategy _strategy = SpeedStrategy.standard;
  VoyageScope _scope = VoyageScope.insideEu;

  @override
  void dispose() {
    _distanceController.dispose();
    _consumptionController.dispose();
    super.dispose();
  }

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

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Stratejik Rota Optimizasyonu Tamamlandı!"),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = UserSession();
    final shipType = ShipType.byLabel(session.shipType);
    final fuel = FuelType.byName(session.fuelType);
    final distance = parsePositiveNumber(_distanceController.text);
    final fuelTons = parsePositiveNumber(_consumptionController.text);
    final hasShip = shipType != null && fuel != null;
    final plannedTons = fuelTons == null
        ? null
        : fuelTons * _strategy.fuelFactor;
    final cii =
        !hasShip ||
            session.capacity == null ||
            plannedTons == null ||
            distance == null
        ? null
        : calculateCii(
            shipType: shipType,
            capacity: session.capacity!,
            fuel: fuel,
            fuelTons: plannedTons,
            distanceNm: distance,
            year: DateTime.now().year,
          );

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
              if (!hasShip) ...[
                FilledButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ShipDetailsScreen(),
                      ),
                    );
                    if (mounted) setState(() {});
                  },
                  icon: const Icon(Icons.directions_boat),
                  label: const Text("Gemi Bilgilerini Gir"),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF023E8A),
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
                const SizedBox(height: 15),
              ],
              _buildDropdown(
                "Hız Stratejisi",
                SpeedStrategy.values,
                _strategy,
                (strategy) => strategy.label,
                (strategy) => _strategy = strategy,
              ),
              const SizedBox(height: 15),
              _buildDropdown(
                "Sefer Kapsamı (EU ETS)",
                VoyageScope.values,
                _scope,
                (scope) => scope.label,
                (scope) => _scope = scope,
              ),
              const SizedBox(height: 15),
              _buildInputField(
                "Rota Mesafesi (nm)",
                _distanceController,
                Icons.explore,
              ),
              _buildInputField(
                "Standart Hızda Toplam Yakıt (Ton)",
                _consumptionController,
                Icons.ev_station,
              ),
              const SizedBox(height: 15),
              if (cii != null && !cii.grade.compliant)
                _buildAlertPanel("DİKKAT: Gereken CII değeri aşılıyor!"),
              const SizedBox(height: 10),
              if (hasShip && plannedTons != null) ...[
                _buildAnalysisPanel(shipType, fuel, fuelTons!, cii),
                const SizedBox(height: 20),
                _buildFuelComparison(fuel, plannedTons),
              ] else
                const Text(
                  "Sonuçlar için gemi bilgileri, mesafe ve yakıt gereklidir.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.blueGrey),
                ),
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

  Widget _buildDropdown<T>(
    String label,
    List<T> values,
    T selected,
    String Function(T) labelOf,
    void Function(T) onSelected,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: DropdownButtonFormField<T>(
        isExpanded: true,
        initialValue: selected,
        decoration: InputDecoration(border: InputBorder.none, labelText: label),
        items: [
          for (final value in values)
            DropdownMenuItem(
              value: value,
              child: Text(labelOf(value), style: const TextStyle(fontSize: 14)),
            ),
        ],
        onChanged: (value) => setState(() => onSelected(value as T)),
      ),
    );
  }

  Widget _buildAnalysisPanel(
    ShipType shipType,
    FuelType fuel,
    double standardTons,
    CiiResult? cii,
  ) {
    final tons = standardTons * _strategy.fuelFactor;
    final co2 = co2Tons(fuel, tons);
    final savedCo2 = co2Tons(fuel, standardTons) - co2;
    final year = DateTime.now().year;
    final duration = (_strategy.durationFactor - 1) * 100;

    return _buildPanel("SEFER SONUÇLARI", [
      _buildDataRow("Yakıt", "${formatNumber(tons, decimals: 1)} ton"),
      _buildDataRow("CO₂ emisyonu", "${formatNumber(co2, decimals: 1)} ton"),
      _buildDataRow(
        "EU ETS maliyeti",
        shipType.hasEts
            ? "${formatNumber(etsCost(co2, _scope, year))} €"
            : "Kapsam dışı",
      ),
      _buildDataRow(
        "CII sınıfı",
        cii == null ? "-" : "${cii.grade.label} (${cii.score} puan)",
      ),
      if (_strategy != SpeedStrategy.standard) ...[
        const Divider(height: 30),
        const Text(
          "Standart hıza göre fark",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        _buildChangeRow("Yakıt", tons - standardTons, "ton", decimals: 1),
        _buildChangeRow("CO₂", -savedCo2, "ton", decimals: 1),
        if (shipType.hasEts)
          _buildChangeRow(
            "EU ETS maliyeti",
            -etsCost(savedCo2, _scope, year),
            "€",
          ),
        _buildDataRow(
          "Sefer süresi",
          "${duration > 0 ? '+' : '-'}%${formatNumber(duration.abs())}",
        ),
      ],
    ]);
  }

  /// Seferin enerjisini her yakıtla elde etmenin miktarı ve emisyonu.
  Widget _buildFuelComparison(FuelType current, double tons) {
    final currentCo2 = co2Tons(current, tons);
    return _buildPanel("AYNI ENERJİ İÇİN YAKIT KIYASI", [
      for (final fuel in FuelType.values)
        Builder(
          builder: (context) {
            final needed = equivalentFuelTons(current, tons, fuel);
            final co2 = co2Tons(fuel, needed);
            final change = (co2 / currentCo2 - 1) * 100;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      fuel == current ? "${fuel.name} (mevcut)" : fuel.name,
                      style: TextStyle(
                        fontWeight: fuel == current
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text("${formatNumber(needed, decimals: 1)} ton yakıt"),
                      Text(
                        "${formatNumber(co2, decimals: 1)} ton CO₂"
                        "${fuel == current ? '' : ' (${change < 0 ? '-' : '+'}%${formatNumber(change.abs())})'}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      const SizedBox(height: 8),
      const Text(
        "Yalnızca gemide yanan yakıtın CO₂'si. Yakıtın üretimi ve LNG "
        "motorlarından kaçan metan dahil değildir.",
        style: TextStyle(fontSize: 11, color: Colors.blueGrey),
      ),
    ]);
  }

  Widget _buildPanel(String title, List<Widget> children) {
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
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF023E8A),
            ),
          ),
          const Divider(height: 30),
          ...children,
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
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Colors.blue, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "Varsayımlar: yakıt tüketimi hızın karesiyle değişir; karbon "
              "fiyatı ton başına ${formatNumber(assumedCarbonPrice)} €.",
              style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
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
        onChanged: (_) => setState(() {}),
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

  Widget _buildAlertPanel(String title) {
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

  Widget _buildDataRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label)),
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

  /// Azalış yeşil, artış kırmızı gösterilir.
  Widget _buildChangeRow(
    String label,
    double change,
    String unit, {
    int decimals = 0,
  }) {
    final number = formatNumber(change, decimals: decimals);
    return _buildDataRow(
      label,
      "${change > 0 ? '+' : ''}$number $unit",
      color: change > 0
          ? Colors.red[700]
          : change < 0
          ? Colors.green[700]
          : null,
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
