import 'package:flutter/material.dart';
import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/emissions.dart';
import '../utils/format.dart';
import 'port_incentives_screen.dart';
import 'ship_details_screen.dart';
import '../widgets/content_width.dart';
import '../widgets/app_card.dart';
import '../widgets/efficiency_tips.dart';
import '../widgets/home_app_bar.dart';
import '../widgets/method_card.dart';
import '../widgets/number_controller.dart';
import '../theme.dart';

/// Analizde yapılan değişiklikler; sekme değişse de oturum boyunca durur.
class VoyageDraft {
  /// Mesafe veya yakıt burada değiştirildiyse true; yoksa son
  /// kaydın değerleri kullanılır.
  bool edited = false;
  double? fuelTons;
  double? distanceNm;
  SpeedStrategy strategy = SpeedStrategy.standard;
  VoyageScope scope = VoyageScope.insideEu;
}

class CalculatorScreen extends StatefulWidget {
  final VoyageDraft? draft;
  const CalculatorScreen({super.key, this.draft});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  late final _draft = widget.draft ?? VoyageDraft();

  /// Başlangıç değerleri denizde geçen son kayıttan gelir.
  double? get _lastFuelTons => UserSession().lastSeaRecord?.fuelTons;
  double? get _lastDistanceNm => UserSession().lastSeaRecord?.distanceNm;

  late final _distanceController = NumberController(
    _draft.edited ? _draft.distanceNm : _lastDistanceNm,
  );
  late final _consumptionController = NumberController(
    _draft.edited ? _draft.fuelTons : _lastFuelTons,
  );

  SpeedStrategy get _strategy => _draft.strategy;
  VoyageScope get _scope => _draft.scope;

  void _saveDraft() => setState(() {
    _draft
      ..edited = true
      ..distanceNm = _distanceController.number
      ..fuelTons = _consumptionController.number;
  });

  /// Burada yazılanları bırakıp son kaydın değerlerine döner.
  void _useHomeValues() => setState(() {
    _draft.edited = false;
    String text(double? value) => value == null ? '' : formatInput(value);
    _distanceController.text = text(_lastDistanceNm);
    _consumptionController.text = text(_lastFuelTons);
  });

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
    final rawCii =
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
    // Tutarsız veriyle sonuç da gösterilmez; yalnızca uyarı çıkar.
    final inconsistent = rawCii != null && !rawCii.plausible;
    final cii = inconsistent ? null : rawCii;

    return Scaffold(
      appBar: HomeAppBar(context.tr('Sefer Analizi', 'Voyage Analysis')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ContentWidth(
          child: Column(
            children: [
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
                (strategy) => _draft.strategy = strategy,
              ),
              const SizedBox(height: 15),
              _buildDropdown(
                context.tr("Sefer Kapsamı (EU ETS)", "Voyage Scope (EU ETS)"),
                VoyageScope.values,
                _scope,
                (scope) => scope.label,
                (scope) => _draft.scope = scope,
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
              if (_draft.edited &&
                  (_distanceController.number != _lastDistanceNm ||
                      _consumptionController.number != _lastFuelTons))
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _useHomeValues,
                    icon: const Icon(Icons.restore, size: 18),
                    label: Text(
                      context.tr(
                        "Son kaydın değerlerine dön",
                        "Use latest record",
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 15),
              if (inconsistent)
                _buildAlertPanel(
                  context.tr(
                    "Yakıt ve mesafe birbiriyle uyumlu görünmüyor, değerleri kontrol edin.",
                    "Fuel and distance do not seem to match, check the values.",
                  ),
                ),
              if (cii != null && !cii.grade.compliant)
                _buildAlertPanel(
                  context.tr(
                    "DİKKAT: Gereken CII değeri aşılıyor!",
                    "WARNING: Required CII exceeded!",
                  ),
                ),
              const SizedBox(height: 10),
              if (inconsistent)
                const SizedBox.shrink()
              else if (hasShip && plannedTons != null) ...[
                _buildAnalysisPanel(shipType, fuel, fuelTons!, cii),
                const SizedBox(height: 20),
                _buildFuelComparison(fuel, plannedTons),
                // Öneriler standart hızdan başlar; başka hız seçiliyken
                // yavaşlama iki kez sayılırdı.
                if (cii != null && _strategy == SpeedStrategy.standard) ...[
                  const SizedBox(height: 20),
                  EfficiencyTips(
                    cii: cii,
                    fuelTons: plannedTons,
                    etsPerTon: shipType.etsApplies(session.capacity)
                        ? etsCost(
                            _ghg(fuel, 1),
                            _scope,
                            DateTime.now().year,
                            session.carbonPrice,
                          )
                        : null,
                  ),
                ],
              ] else
                Text(
                  context.tr(
                    'Gemi bilgileri, mesafe ve yakıt gereklidir.',
                    'Ship details, distance and fuel are required.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mutedText),
                ),

              const SizedBox(height: 20),
              if (fuel != null) ...[
                MethodCard(fuel: fuel, scope: _scope),
                const SizedBox(height: 16),
              ],
              AppCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.anchor),
                  title: Text(context.tr('Yeşil limanlar', 'Green ports')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PortIncentivesScreen(),
                    ),
                  ),
                ),
              ),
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

  /// EU ETS'nin saydığı sera gazı (ton CO₂ eşdeğeri).
  double _ghg(FuelType fuel, double tons) => etsGhgTons(
    fuel,
    tons,
    engine: UserSession().lngEngine,
    year: DateTime.now().year,
  );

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
    final etsApplies = shipType.etsApplies(UserSession().capacity);
    double cost(double tons) =>
        etsCost(_ghg(fuel, tons), _scope, year, UserSession().carbonPrice);
    final duration = (_strategy.durationFactor - 1) * 100;

    return _buildPanel(context.tr("Sefer sonuçları", "Voyage results"), [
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
        etsApplies
            ? "${formatNumber(cost(tons))} €"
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
        if (etsApplies)
          _buildChangeRow(
            context.tr("EU ETS maliyeti", "EU ETS cost"),
            cost(tons) - cost(standardTons),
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
    final currentGhg = _ghg(current, tons);
    return _buildPanel(
      context.tr(
        "Aynı enerji için yakıt kıyası",
        "Fuel comparison at equal energy",
      ),
      [
        for (final fuel in FuelType.values)
          Builder(
            builder: (context) {
              final needed = equivalentFuelTons(current, tons, fuel);
              final ghg = _ghg(fuel, needed);
              final change = (ghg / currentGhg - 1) * 100;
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
                              "${formatNumber(ghg, decimals: 1)} ton CO₂e",
                              "${formatNumber(ghg, decimals: 1)} t CO₂e",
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
        onChanged: (_) => _saveDraft(),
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
                color: dangerText,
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
