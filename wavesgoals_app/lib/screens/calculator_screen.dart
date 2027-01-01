import 'package:flutter/material.dart';
import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/emissions.dart';
import '../utils/format.dart';
import 'ship_details_screen.dart';
import '../widgets/content_width.dart';
import '../widgets/number_controller.dart';

class CalculatorScreen extends StatefulWidget {
  /// Ana ekranda girilen değerler; aynı girdi burada da aynı sınıfı verir.
  final double? fuelTons;
  final double? distanceNm;
  const CalculatorScreen({super.key, this.fuelTons, this.distanceNm});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  late final _distanceController = NumberController(widget.distanceNm);
  late final _consumptionController = NumberController(widget.fuelTons);

  SpeedStrategy _strategy = SpeedStrategy.standard;
  VoyageScope _scope = VoyageScope.insideEu;

  @override
  void dispose() {
    _distanceController.dispose();
    _consumptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = UserSession();
    final shipType = session.shipType;
    final fuel = session.fuelType;
    final distance = _distanceController.number;
    final fuelTons = _consumptionController.number;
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
        title: Text(
          context.tr("Sefer Analizi", "Voyage Analysis"),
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
          child: ContentWidth(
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
                    label: Text(
                      context.tr("Gemi Bilgilerini Gir", "Enter Ship Details"),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF023E8A),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  ),
                  const SizedBox(height: 15),
                ],
                _buildDropdown(
                  context.tr("Hız Stratejisi", "Speed Strategy"),
                  SpeedStrategy.values,
                  _strategy,
                  (strategy) => strategy.label,
                  (strategy) => _strategy = strategy,
                ),
                const SizedBox(height: 15),
                _buildDropdown(
                  context.tr("Sefer Kapsamı (EU ETS)", "Voyage Scope (EU ETS)"),
                  VoyageScope.values,
                  _scope,
                  (scope) => scope.label,
                  (scope) => _scope = scope,
                ),
                const SizedBox(height: 15),
                _buildInputField(
                  context.tr(
                    "Sefer Mesafesi (Deniz Mili)",
                    "Voyage Distance (nm)",
                  ),
                  _distanceController,
                  Icons.explore,
                ),
                _buildInputField(
                  context.tr(
                    "Standart Hızda Toplam Yakıt (Ton)",
                    "Total Fuel at Standard Speed (t)",
                  ),
                  _consumptionController,
                  Icons.ev_station,
                ),
                const SizedBox(height: 15),
                if (cii != null && !cii.grade.compliant)
                  _buildAlertPanel(
                    context.tr(
                      "DİKKAT: Gereken CII değeri aşılıyor!",
                      "WARNING: Required CII exceeded!",
                    ),
                  ),
                const SizedBox(height: 10),
                if (hasShip && plannedTons != null) ...[
                  _buildAnalysisPanel(shipType, fuel, fuelTons!, cii),
                  const SizedBox(height: 20),
                  _buildFuelComparison(fuel, plannedTons),
                ] else
                  Text(
                    context.tr(
                      "Sonuçlar için gemi bilgileri, mesafe ve yakıt gereklidir.",
                      "Enter the ship details, distance and fuel to see results.",
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.blueGrey),
                  ),

                const SizedBox(height: 20),
              ],
            ),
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

    return _buildPanel(context.tr("SEFER SONUÇLARI", "VOYAGE RESULTS"), [
      _buildDataRow(
        context.tr("Yakıt", "Fuel"),
        context.tr(
          "${formatNumber(tons, decimals: 1)} ton",
          "${formatNumber(tons, decimals: 1)} t",
        ),
      ),
      _buildDataRow(
        context.tr("CO₂ emisyonu", "CO₂ emissions"),
        context.tr(
          "${formatNumber(co2, decimals: 1)} ton",
          "${formatNumber(co2, decimals: 1)} t",
        ),
      ),
      _buildDataRow(
        context.tr("EU ETS maliyeti", "EU ETS cost"),
        shipType.hasEts
            ? "${formatNumber(etsCost(co2, _scope, year))} €"
            : context.tr("Kapsam dışı", "Out of scope"),
      ),
      _buildDataRow(
        context.tr("CII sınıfı", "CII class"),
        cii == null
            ? "-"
            : context.tr(
                "${cii.grade.label} (${cii.score} puan)",
                "${cii.grade.label} (${cii.score} points)",
              ),
      ),
      if (_strategy != SpeedStrategy.standard) ...[
        const Divider(height: 30),
        Text(
          context.tr("Standart hıza göre fark", "Change from standard speed"),
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        _buildChangeRow(
          context.tr("Yakıt", "Fuel"),
          tons - standardTons,
          context.tr("ton", "t"),
          decimals: 1,
        ),
        _buildChangeRow("CO₂", -savedCo2, context.tr("ton", "t"), decimals: 1),
        if (shipType.hasEts)
          _buildChangeRow(
            context.tr("EU ETS maliyeti", "EU ETS cost"),
            -etsCost(savedCo2, _scope, year),
            "€",
          ),
        _buildDataRow(
          context.tr("Sefer süresi", "Voyage time"),
          "${duration > 0 ? '+' : '-'}${formatPercent(duration.abs())}",
        ),
      ],
    ]);
  }

  /// Seferin enerjisini her yakıtla elde etmenin miktarı ve emisyonu.
  Widget _buildFuelComparison(FuelType current, double tons) {
    final currentCo2 = co2Tons(current, tons);
    return _buildPanel(
      context.tr(
        "AYNI ENERJİ İÇİN YAKIT KIYASI",
        "FUEL COMPARISON AT EQUAL ENERGY",
      ),
      [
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
                        fuel == current
                            ? context.tr(
                                "${fuel.name} (mevcut)",
                                "${fuel.name} (current)",
                              )
                            : fuel.name,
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
                        Text(
                          context.tr(
                            "${formatNumber(needed, decimals: 1)} ton yakıt",
                            "${formatNumber(needed, decimals: 1)} t of fuel",
                          ),
                        ),
                        Text(
                          [
                            context.tr(
                              "${formatNumber(co2, decimals: 1)} ton CO₂",
                              "${formatNumber(co2, decimals: 1)} t CO₂",
                            ),
                            if (fuel != current)
                              "(${change < 0 ? '-' : '+'}${formatPercent(change.abs())})",
                          ].join(' '),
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
        Text(
          context.tr(
            "Yalnızca gemide yanan yakıtın CO₂'si. Yakıtın üretimi ve LNG "
                "motorlarından kaçan metan dahil değildir.",
            "CO₂ from fuel burned on board only. Fuel production and methane slip from LNG engines are not included.",
          ),
          style: TextStyle(fontSize: 11, color: Colors.blueGrey),
        ),
      ],
    );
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
              context.tr(
                "Varsayımlar: yakıt tüketimi hızın karesiyle değişir; karbon "
                    "fiyatı ton başına ${formatNumber(assumedCarbonPrice)} €.",
                "Assumptions: fuel use changes with the square of speed; the carbon price is €${formatNumber(assumedCarbonPrice)} per tonne.",
              ),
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
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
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
