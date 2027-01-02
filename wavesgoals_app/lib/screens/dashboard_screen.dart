import 'package:flutter/material.dart';
import 'certificate_screen.dart';
import 'port_incentives_screen.dart';
import 'insurance_risk_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'ship_details_screen.dart';
import '../l10n/app_language.dart';
import '../models/daily_record.dart';
import '../models/user_session.dart';
import '../services/account_store.dart';
import '../services/emissions.dart';
import '../utils/format.dart';
import '../widgets/cii_card.dart';
import '../widgets/content_width.dart';
import '../widgets/language_button.dart';
import '../widgets/number_controller.dart';
import '../theme.dart';

class DashboardScreen extends StatefulWidget {
  final String imoNumber;
  const DashboardScreen({super.key, required this.imoNumber});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _fuelController = NumberController(UserSession().dailyFuelTons);
  final _distanceController = NumberController(UserSession().dailyDistanceNm);

  double? _valueOf(NumberController controller, double limit) {
    final value = controller.number;
    return value != null && value <= limit ? value : null;
  }

  /// Girilen değerleri hesaba yazar; sonraki açılışta hazır gelirler.
  void _saveInputs() {
    setState(() {});
    UserSession()
      ..dailyFuelTons = _valueOf(_fuelController, maxDailyFuelTons)
      ..dailyDistanceNm = _valueOf(_distanceController, maxDailyDistanceNm);
    AccountStore.save();
  }

  @override
  void dispose() {
    _fuelController.dispose();
    _distanceController.dispose();
    super.dispose();
  }

  /// Ekranı açar; gemi bilgileri orada değişmiş olabileceği için dönüşte yeniler.
  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) setState(() {});
  }

  String? _inputError(NumberController controller, double limit) {
    if (controller.text.trim().isEmpty) return null;
    final value = controller.number;
    if (value == null) {
      return context.tr(
        "0'dan büyük bir sayı girin",
        "Enter a number greater than 0",
      );
    }
    return value > limit
        ? context.tr(
            "Bir gün için en fazla ${formatNumber(limit)} olabilir",
            "Can be at most ${formatNumber(limit)} per day",
          )
        : null;
  }

  /// Skor yoksa kullanıcıya nedenini söyler.
  String _missingScoreReason(
    ShipType? type,
    double? fuel,
    double? distance,
    CiiResult? raw,
  ) {
    if (type == null) {
      return context.tr(
        "Skor için gemi bilgilerini girin",
        "Enter ship details to get a score",
      );
    }
    if (type == ShipType.other) {
      return context.tr(
        "Bu gemi türü için CII hesaplanamıyor",
        "CII cannot be calculated for this ship type",
      );
    }
    if (!type.hasCii) {
      return context.tr(
        "CII bu gemi türüne uygulanmaz",
        "CII does not apply to this ship type",
      );
    }
    if (UserSession().capacity == null) {
      return context.tr(
        "Skor için gemi bilgilerini girin",
        "Enter ship details to get a score",
      );
    }
    if (fuel == null) {
      return context.tr(
        "Skor için yakıt tüketimini girin",
        "Enter fuel consumption to get a score",
      );
    }
    if (distance == null) {
      return context.tr(
        "Skor için günlük mesafeyi girin",
        "Enter daily distance to get a score",
      );
    }
    if (raw != null) {
      return raw.attained < raw.required
          ? context.tr(
              "Yakıt bu mesafe için çok az görünüyor, değerleri kontrol edin",
              "Fuel looks too low for this distance, check the values",
            )
          : context.tr(
              "Yakıt bu mesafe için çok fazla görünüyor. Limanda geçen günler skor için uygun değildir",
              "Fuel looks too high for this distance. Days in port are not suitable for a score",
            );
    }
    return context.tr(
      "CII 5.000 GT altındaki gemilere uygulanmaz",
      "CII does not apply to ships under 5,000 GT",
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = UserSession();
    final shipName =
        session.shipName ??
        context.tr("Gemi adı girilmedi", "Ship name not entered");
    final shipType = session.shipType;
    final fuelType = session.fuelType;
    final capacity = session.capacity;
    final fuelTons = session.dailyFuelTons;
    final distanceNm = session.dailyDistanceNm;
    final year = DateTime.now().year;
    final level = session.level ?? DetailLevel.balanced;

    final co2 = fuelType == null || fuelTons == null
        ? null
        : co2Tons(fuelType, fuelTons);
    final ghg = fuelType == null || fuelTons == null
        ? null
        : etsGhgTons(fuelType, fuelTons, engine: session.lngEngine, year: year);
    final cii = session.dailyCii(year);
    final etsApplies = shipType?.etsApplies(capacity) ?? true;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Ana Ekran', 'Dashboard')),
        actions: const [LanguageButton(color: Colors.white)],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFCAF0F8), Color(0xFFF4F9FD)],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final entry = <Widget>[
              if (session.isDemo) _buildDemoBanner(),
              _VisualScoreCard(
                cii: cii,
                missingReason: _missingScoreReason(
                  shipType,
                  fuelTons,
                  distanceNm,
                  session.rawDailyCii(year),
                ),
                imoNumber: widget.imoNumber,
                shipName: shipName,
              ),
              const SizedBox(height: 20),

              if (shipType == null || fuelType == null) ...[
                FilledButton.icon(
                  onPressed: () => _open(const ShipDetailsScreen()),
                  icon: const Icon(Icons.directions_boat),
                  label: Text(
                    context.tr("Gemi Bilgilerini Gir", "Enter Ship Details"),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF023E8A),
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              _buildNumberField(
                context.tr(
                  "Günlük Yakıt Tüketimi (Ton)",
                  "Daily Fuel Consumption (t)",
                ),
                Icons.gas_meter,
                _fuelController,
                maxDailyFuelTons,
              ),
              const SizedBox(height: 12),
              _buildNumberField(
                context.tr("Günlük Mesafe (Deniz Mili)", "Daily Distance (nm)"),
                Icons.explore,
                _distanceController,
                maxDailyDistanceNm,
              ),
              const SizedBox(height: 12),
              _buildSaveButton(cii),
              const SizedBox(height: 6),
              Text(
                _historySummary(year),
                style: const TextStyle(fontSize: 12, color: mutedText),
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  _StatCard(
                    title: context.tr(
                      "Günlük CO₂ Emisyonu",
                      "Daily CO₂ Emissions",
                    ),
                    value: co2 == null
                        ? "-"
                        : context.tr(
                            "${formatNumber(co2, decimals: 1)} ton",
                            "${formatNumber(co2, decimals: 1)} t",
                          ),
                    icon: Icons.cloud_outlined,
                    color: Colors.blueGrey,
                  ),
                  const SizedBox(width: 16),
                  _StatCard(
                    title: context.tr(
                      "Günlük EU ETS Maliyeti",
                      "Daily EU ETS Cost",
                    ),
                    value: !etsApplies
                        ? context.tr("Kapsam dışı", "Out of scope")
                        : ghg == null
                        ? "-"
                        : "${formatNumber(etsCost(ghg, VoyageScope.insideEu, year, session.carbonPrice))} €",
                    icon: Icons.euro,
                    color: Colors.blue,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                context.tr(
                  "EU ETS maliyeti AB limanları arası sefer ve ton başına "
                      "${formatNumber(UserSession().carbonPrice)} € karbon fiyatı varsayar; metan ve azot oksit dahildir. "
                      "5.000 GT altındaki gemiler kapsam dışıdır.",
                  "EU ETS cost assumes a voyage between EU ports and a carbon price of €${formatNumber(UserSession().carbonPrice)} per tonne; methane and nitrous oxide are included. Ships under 5,000 GT are out of scope.",
                ),
                style: TextStyle(fontSize: 12, color: mutedText),
              ),

              if (cii != null && level == DetailLevel.simple) ...[
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    "Skor, günlük veriden yapılan bir tahmindir.",
                    "The score is an estimate from daily data.",
                  ),
                  style: TextStyle(fontSize: 12, color: mutedText),
                ),
              ],
            ];
            final results = <Widget>[
              if (cii != null && level != DetailLevel.simple)
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: CiiCard(
                    title: context.tr(
                      "Karbon Yoğunluğu (CII $year)",
                      "Carbon Intensity (CII $year)",
                    ),
                    cii: cii,
                    note: context.tr(
                      "Birim: g CO₂ / (${shipType!.capacityUnit} · deniz mili). Resmi sınıf bir yılın toplam "
                          "verisiyle ve yalnızca 5.000 GT ve üzeri gemilere verilir; bu sonuç "
                          "günlük veriden tahmindir.",
                      "Unit: g CO₂ / (${shipType.capacityUnit} · nm). The official rating uses a full year of data and only covers ships of 5,000 GT and above; this is an estimate from daily data.",
                    ),
                  ),
                ),
              if (co2 != null && level == DetailLevel.detailed)
                _CalculationSteps(
                  fuel: fuelType!,
                  fuelTons: fuelTons!,
                  distanceNm: distanceNm,
                  capacity: capacity,
                  shipType: shipType,
                  cii: cii,
                  ghg: ghg!,
                  year: year,
                ),
              if (cii != null)
                _EfficiencyTips(
                  cii: cii,
                  fuelTons: fuelTons!,
                  etsPerTon: etsApplies
                      ? etsCost(
                          ghg! / fuelTons,
                          VoyageScope.insideEu,
                          year,
                          session.carbonPrice,
                        )
                      : null,
                ),
            ];
            final tools = <Widget>[
              Text(
                context.tr("Araçlar", "Tools"),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0D1B2A),
                ),
              ),
              const SizedBox(height: 10),

              _buildMenuButton(
                context,
                context.tr("Yeşil Limanlar", "Green Ports"),
                context.tr(
                  "Rotterdam ve Singapur indirim koşulları",
                  "Discount terms in Rotterdam and Singapore",
                ),
                Icons.map,
                const PortIncentivesScreen(),
                Colors.orange,
              ),
              _buildMenuButton(
                context,
                context.tr("Yakıt Güvenliği Listesi", "Fuel Safety Checklist"),
                context.tr(
                  "Öz değerlendirme listesi ve PDF",
                  "Self-assessment checklist and PDF",
                ),
                Icons.admin_panel_settings,
                const InsuranceRiskScreen(),
                const Color(0xFF023E8A),
              ),

              _buildMenuButton(
                context,
                context.tr("Skor Belgesi", "Score Certificate"),
                context.tr(
                  "C sınıfı ve üzeri için PDF",
                  "PDF for class C and above",
                ),
                Icons.verified_user,
                const CertificateScreen(),
                const Color(0xFF2ECC71),
              ),
            ];
            final extras = <Widget>[
              if (level != DetailLevel.simple) _MarineLifeAwareness(co2: co2),
              if (level == DetailLevel.detailed) const _RegulationSummary(),
            ];
            const gap = SizedBox(height: 25);
            Widget column(List<Widget> children) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            );

            final wide = constraints.maxWidth >= 900;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ContentWidth(
                maxWidth: wide ? 1120 : 720,
                child: Column(
                  children: [
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: column([...entry, gap, ...tools])),
                          const SizedBox(width: 24),
                          Expanded(
                            child: column([
                              ...results,
                              if (results.isNotEmpty) gap,
                              ...extras,
                            ]),
                          ),
                        ],
                      )
                    else
                      column([
                        ...entry,
                        gap,
                        ...results,
                        if (results.isNotEmpty) gap,
                        ...tools,
                        ...extras,
                      ]),
                    const SizedBox(height: 30),
                    const _FooterLegalSection(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDemoBanner() => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8E1),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.amber),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            context.tr(
              "Örnek veriyle geziyorsunuz, girdikleriniz kaydedilmez.",
              "You are browsing with sample data; nothing you enter is saved.",
            ),
          ),
        ),
        TextButton(
          onPressed: _leaveDemo,
          child: Text(context.tr("Hesap Aç", "Sign Up")),
        ),
      ],
    ),
  );

  Future<void> _leaveDemo() async {
    await AccountStore.logout();
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
    navigator.push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
  }

  /// Yazılı değerleri bugünün kaydı olarak geçmişe ekler.
  Widget _buildSaveButton(CiiResult? cii) {
    final session = UserSession();
    final fuel = session.fuelType;
    final fuelTons = session.dailyFuelTons;
    final distanceNm = session.dailyDistanceNm;
    final today = DateTime.now();
    final consistent = cii != null || session.rawDailyCii(today.year) == null;
    final record =
        fuel == null || fuelTons == null || distanceNm == null || !consistent
        ? null
        : DailyRecord(
            date: today,
            fuel: fuel,
            engine: session.lngEngine,
            fuelTons: fuelTons,
            distanceNm: distanceNm,
          );
    final existing = session.recordOn(today);
    final saved =
        record != null && existing != null && existing.sameValues(record);

    return OutlinedButton.icon(
      onPressed: record == null || saved
          ? null
          : () {
              setState(() => session.saveRecord(record));
              AccountStore.save();
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      tr(
                        'Bugünün verisi geçmişe eklendi.',
                        "Today's data was added to the history.",
                      ),
                    ),
                  ),
                );
            },
      icon: Icon(saved ? Icons.check : Icons.save_outlined),
      label: Text(
        saved
            ? context.tr('Bugün Kaydedildi', 'Saved for Today')
            : existing != null
            ? context.tr('Bugünün Kaydını Güncelle', "Update Today's Record")
            : context.tr('Bugünü Kaydet', 'Save Today'),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        disabledForegroundColor: mutedText,
        minimumSize: const Size(double.infinity, 50),
      ),
    );
  }

  /// Kaydet düğmesinin altında yazan kısa durum.
  String _historySummary(int year) {
    final session = UserSession();
    final summary = session.yearSummary(year);
    if (summary.records.isEmpty) {
      return context.tr(
        "Kaydettikçe Geçmiş sekmesinde grafik ve yıllık sınıf oluşur.",
        "Saved days build your chart and annual class in the History tab.",
      );
    }
    final cii = session.yearCii(summary);
    final days = summary.records.length;
    return cii == null || !cii.plausible
        ? context.tr("$year: $days gün kayıtlı", "$year: $days days recorded")
        : context.tr(
            "$year: $days gün kayıtlı, yıllık sınıf ${cii.grade.label}",
            "$year: $days days recorded, annual class ${cii.grade.label}",
          );
  }

  Widget _buildNumberField(
    String label,
    IconData icon,
    NumberController controller,
    double limit,
  ) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 16,
        color: Color(0xFF023E8A),
      ),
      decoration: InputDecoration(
        labelText: label,
        errorText: _inputError(controller, limit),
        labelStyle: const TextStyle(
          color: Color(0xFF023E8A),
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
        prefixIcon: Icon(icon, color: const Color(0xFF023E8A)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      onChanged: (_) => _saveInputs(),
    );
  }

  Widget _buildMenuButton(
    BuildContext context,
    String title,
    String sub,
    IconData icon,
    Widget target,
    Color iconBgColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.blueGrey.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconBgColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconBgColor, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: Color(0xFF023E8A),
          ),
        ),
        subtitle: Text(sub, style: TextStyle(fontSize: 12, color: mutedText)),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 14,
          color: Color(0xFF0077B6),
        ),
        onTap: () => _open(target),
      ),
    );
  }
}

/// Hesaptan çıkan, rakamlı öneriler. Aynı mesafenin gidildiği varsayılır.
class _EfficiencyTips extends StatelessWidget {
  final CiiResult cii;
  final double fuelTons;

  /// Ton yakıt başına EU ETS maliyeti (€); kapsam dışıysa null.
  final double? etsPerTon;

  const _EfficiencyTips({
    required this.cii,
    required this.fuelTons,
    required this.etsPerTon,
  });

  /// Yukarı yuvarlanır; yazılan kadar azaltınca hedefe gerçekten ulaşılır.
  String _tons(double tons) =>
      formatNumber((tons * 10 - 1e-6).ceil() / 10, decimals: 1);

  String _saving(BuildContext context, double tons) => etsPerTon == null
      ? ''
      : context.tr(
          ' EU ETS maliyeti günde ${formatNumber(tons * etsPerTon!)} € düşer.',
          ' EU ETS cost falls by €${formatNumber(tons * etsPerTon!)} a day.',
        );

  @override
  Widget build(BuildContext context) {
    final grade = cii.grade;
    if (grade == CiiGrade.a) {
      return Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.green.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.tr(
                  "Gemi en iyi sınıfta (A).",
                  "The ship is in the best class (A).",
                ),
                style: const TextStyle(color: successText),
              ),
            ),
          ],
        ),
      );
    }

    // Uygun olmayan gemide hedef C, uygun olanda bir üst sınıftır.
    final target = grade.compliant
        ? CiiGrade.values[grade.index - 1]
        : CiiGrade.c;
    final reduction = cii.reductionFor(target);
    final neededTons = fuelTons * reduction;

    const eco = SpeedStrategy.eco;
    final slowerTons = fuelTons * (1 - eco.fuelFactor);
    final slowerGrade = cii.gradeAt(eco.fuelFactor);
    final longer = (eco.durationFactor - 1) * 100;

    final tips = <(IconData, String)>[
      (
        Icons.flag_outlined,
        context.tr(
          "${target.label} sınıfı için günlük yakıtı en az ${_tons(neededTons)} ton "
              "(${formatPercent(reduction * 100, decimals: 1)}) azaltın.${_saving(context, neededTons)}",
          "To reach class ${target.label}, cut daily fuel by at least ${_tons(neededTons)} t "
              "(${formatPercent(reduction * 100, decimals: 1)}).${_saving(context, neededTons)}",
        ),
      ),
      (
        Icons.speed,
        context.tr(
          "Hızı %10 azaltırsanız yakıt günde yaklaşık ${formatNumber(slowerTons, decimals: 1)} ton azalır; "
              "${slowerGrade == grade ? 'sınıf ${grade.label} olarak kalır' : 'sınıf ${grade.label} → ${slowerGrade.label} olur'}, "
              "sefer ${formatPercent(longer)} uzar.${_saving(context, slowerTons)}",
          "Sailing 10% slower cuts fuel by about ${formatNumber(slowerTons, decimals: 1)} t a day; "
              "the class ${slowerGrade == grade ? 'stays ${grade.label}' : 'goes ${grade.label} → ${slowerGrade.label}'} "
              "and the voyage takes ${formatPercent(longer)} longer.${_saving(context, slowerTons)}",
        ),
      ),
      (
        Icons.cleaning_services,
        context.tr(
          "Gövde temizliği ve pervane parlatma da yakıtı azaltır; ne kadar azaltacağı geminin durumuna bağlıdır.",
          "Hull cleaning and propeller polishing also cut fuel; how much depends on the ship's condition.",
        ),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr("Verimlilik Önerileri", "Efficiency Tips"),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFFBF360C),
            ),
          ),
          for (final (icon, text) in tips)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: const Color(0xFFBF360C), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(text, style: const TextStyle(fontSize: 13)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _VisualScoreCard extends StatelessWidget {
  final CiiResult? cii;
  final String missingReason;
  final String imoNumber;
  final String shipName;

  const _VisualScoreCard({
    required this.cii,
    required this.missingReason,
    required this.imoNumber,
    required this.shipName,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF00507F), Color(0xFF023E8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF023E8A).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 10),
          ),
        ],
        image: const DecorationImage(
          image: AssetImage('assets/ship_background.jpg'),
          fit: BoxFit.cover,
          opacity: 0.12, // Azaltılmış opaklık, yazı okunabilirliği için
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr("WavesGoals Skoru", "WavesGoals Score™"),
            style: TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 5),
          Text(
            shipName,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          Text(
            "IMO: $imoNumber",
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
          const SizedBox(height: 10),
          if (cii case final cii?) ...[
            Text(
              "${cii.score}",
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: gradeColor(cii.grade),
              ),
            ),
            Text(
              context.tr(
                "Durum: ${cii.grade.description} (Sınıf ${cii.grade.label})",
                "Status: ${cii.grade.description} (Class ${cii.grade.label})",
              ),
              style: const TextStyle(color: Colors.white),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    missingReason,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
        ),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: mutedText),
            ),
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Detaylı" düzeyde skorun ve maliyetin nasıl hesaplandığını adım adım yazar.
class _CalculationSteps extends StatelessWidget {
  final FuelType fuel;
  final double fuelTons;
  final double? distanceNm;
  final double? capacity;
  final ShipType? shipType;
  final CiiResult? cii;
  final double ghg;
  final int year;

  const _CalculationSteps({
    required this.fuel,
    required this.fuelTons,
    required this.distanceNm,
    required this.capacity,
    required this.shipType,
    required this.cii,
    required this.ghg,
    required this.year,
  });

  @override
  Widget build(BuildContext context) {
    final co2 = co2Tons(fuel, fuelTons);
    String number(double value, [int decimals = 2]) =>
        formatNumber(value, decimals: decimals);
    final ton = context.tr('ton', 't');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('Hesap Adımları', 'Calculation Steps'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          _step(
            context.tr('CO₂ emisyonu', 'CO₂ emissions'),
            '${number(fuelTons)} $ton ${fuel.name} × ${number(fuel.co2Factor, 3)} = ${number(co2)} $ton',
          ),
          if (shipType?.etsApplies(capacity) ?? true) ...[
            _step(
              context.tr(
                'Metan ve azot oksit dahil (CO₂ eşdeğeri)',
                'Including methane and nitrous oxide (CO₂ equivalent)',
              ),
              '${number(fuelTons)} $ton ${fuel.name} × ${number(ghg / fuelTons, 3)} = ${number(ghg)} $ton',
            ),
            _step(
              context.tr('EU ETS maliyeti', 'EU ETS cost'),
              '${number(ghg)} $ton × ${formatPercent(etsPhaseIn(year) * 100)} × ${number(UserSession().carbonPrice, 0)} € = ${number(etsCost(ghg, VoyageScope.insideEu, year, UserSession().carbonPrice), 0)} €',
            ),
          ],
          if (cii case final cii?) ...[
            _step(
              context.tr('Geminin karbon yoğunluğu', 'Attained CII'),
              '${number(co2)} $ton × ${number(1000000, 0)} ÷ (${number(capacity!, 0)} ${shipType!.capacityUnit} × ${number(distanceNm!, 0)}) = ${number(cii.attained)}',
            ),
            _step(
              context.tr(
                'Gereken karbon yoğunluğu ($year)',
                'Required CII ($year)',
              ),
              '${number(cii.reference)} × (1 − ${formatPercent(ciiReductionPercent(year), decimals: 3)}) = ${number(cii.required)}',
            ),
            _step(
              context.tr(
                'Sınıf: gemi ÷ gereken = ${number(cii.attained / cii.required)}',
                'Class: attained ÷ required = ${number(cii.attained / cii.required)}',
              ),
              [
                for (final (index, bound) in cii.bounds.indexed)
                  '${CiiGrade.values[index].label} ≤ ${number(bound)}',
              ].join(' · '),
            ),
          ],
        ],
      ),
    );
  }

  Widget _step(String title, String formula) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 12, color: mutedText)),
        Text(formula),
      ],
    ),
  );
}

/// Dörtte bir oranı: Global Carbon Budget 2024 (2014–2023 için %26).
class _MarineLifeAwareness extends StatelessWidget {
  /// Günlük CO₂ (ton); girilmediyse null.
  final double? co2;
  const _MarineLifeAwareness({required this.co2});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFE1F5FE), // Light cyan background
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFB3E5FC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.waves, color: Color(0xFF0277BD), size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.tr("Deniz Sağlığı", "Ocean Health"),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF01579B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            context.tr(
              "Okyanuslar, insan kaynaklı CO₂'nin yaklaşık dörtte birini emer. Bu da suyu asitleştirir; mercanlara ve kabuklu canlılara zarar verir.",
              "Oceans absorb about a quarter of human-made CO₂. This makes the water more acidic and harms corals and shellfish.",
            ),
            style: const TextStyle(color: mutedText, fontSize: 13),
          ),
          if (co2 case final co2?) ...[
            const SizedBox(height: 10),
            Text(
              context.tr(
                "Girdiğiniz günün payı: yaklaşık ${formatNumber(co2 / 4, decimals: 1)} ton CO₂",
                "Share for the day you entered: about ${formatNumber(co2 / 4, decimals: 1)} t CO₂",
              ),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF01579B),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FooterLegalSection extends StatelessWidget {
  const _FooterLegalSection();

  void _showLegals(BuildContext context, String title, String content) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                  ),
                ],
              ),
              const Divider(),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    content.trim(),
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: () => _showLegals(
            context,
            context.tr("Verileriniz Nerede?", "Where Is Your Data?"),
            context.tr(
              """
Bu sürüm bir prototiptir ve sunucusu yoktur.

- Hesabınız ve girdiğiniz bilgiler bu cihazda saklanır. Çıkış yapmak bunları silmez; profildeki "Hesabı Sil" düğmesi siler.
- Uygulama bu bilgileri hiçbir yere göndermez. Oluşturduğunuz PDF'leri paylaşmak sizin seçiminizdir.
- Şifrenizin kendisi saklanmaz, yalnızca geri döndürülemeyen bir özeti tutulur. Unutulursa sıfırlanamaz.
- Diğer bilgiler ek şifreleme olmadan saklanır. Uygulama bir güvenlik denetiminden geçmemiştir.
          """,
              """
This is a prototype and has no server.

- Your account and the information you enter are stored on this device. Logging out does not delete them; the "Delete Account" button in your profile does.
- The app does not send this information anywhere. Sharing the PDFs you create is your choice.
- The password itself is not stored, only a one-way hash of it. A forgotten password cannot be reset.
- Other information is stored without extra encryption. The app has not had a security audit.
          """,
            ),
          ),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE3F2FD),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.blueGrey,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.smartphone,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.tr(
                      "Verileriniz yalnızca bu cihazda",
                      "Your data stays on this device",
                    ),
                    style: TextStyle(
                      color: mutedText,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                const Icon(
                  Icons.info_outline,
                  color: Colors.blueGrey,
                  size: 20,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Alt Linkler (KVKK vb.)
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            _buildLink(
              context,
              context.tr("KVKK", "Data Notice"),
              context.tr(
                """
Kayıt formu IMO numarası, gemi bilgileri, e-posta ve şifre ister. Bu bilgiler yalnızca bu cihazda saklanır; şifrenin kendisi yerine özeti tutulur ve hiçbiri bir sunucuya aktarılmaz. Profildeki "Hesabı Sil" düğmesi hepsini siler.

Bu metin hukuki bir aydınlatma metni değildir. Uygulama gerçek kullanıcılara açılmadan önce 6698 sayılı Kanun'a uygun bir metin hazırlanmalıdır.
            """,
                """
The sign-up form asks for an IMO number, ship details, an email address and a password. These are stored only on this device; a hash is kept instead of the password, and nothing is sent to a server. The "Delete Account" button in your profile deletes everything.

This is not a legal privacy notice. Before the app is opened to real users, a notice that complies with Turkish Law No. 6698 (KVKK) must be prepared.
            """,
              ),
            ),
            _buildLink(
              context,
              context.tr("Gizlilik", "Privacy"),
              context.tr(
                """
- Uygulama konumunuzu kullanmaz.
- Yakıt ve mesafe verileriniz yalnızca bu cihazda saklanır, istatistik için toplanmaz.
- Reklam veya izleme aracı yoktur.
            """,
                """
- The app does not use your location.
- Your fuel and distance data is stored only on this device and is not collected for statistics.
- There are no ads or trackers.
            """,
              ),
            ),
            _buildLink(
              context,
              context.tr("Kullanım Şartları", "Terms of Use"),
              context.tr(
                """
1. Bu uygulama bilgilendirme amaçlı bir prototiptir.
2. Emisyon, skor ve maliyet değerleri tahmindir; resmi raporlama, sigorta veya ticari kararlar için tek başına kullanılmamalıdır.
3. Liman teşvikleri örnek veridir.
            """,
                """
1. This app is a prototype for information purposes.
2. Emission, score and cost values are estimates; they should not be the sole basis for official reporting, insurance or commercial decisions.
3. Port incentives are sample data.
            """,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          context.tr(
            "v1.0.0 (prototip) - WavesGoals",
            "v1.0.0 (prototype) - WavesGoals",
          ),
          style: TextStyle(color: mutedText, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildLink(BuildContext context, String text, String modalContent) {
    return TextButton(
      onPressed: () => _showLegals(context, text, modalContent),
      style: TextButton.styleFrom(foregroundColor: mutedText),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}

class _RegulationSummary extends StatelessWidget {
  const _RegulationSummary();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 25),
        Text(
          context.tr("Regülasyon Özeti", "Regulation Summary"),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0D1B2A),
          ),
        ),
        const SizedBox(height: 15),
        _buildNewsItem(
          Icons.euro,
          "EU ETS",
          context.tr(
            "Denizcilik 2024'ten beri AB emisyon ticaret sisteminde. 2026'dan itibaren kapsamdaki emisyonun tamamı için ödeme gerekiyor; metan ve azot oksit de sayılıyor.",
            "Shipping has been in the EU emissions trading system since 2024. From 2026, all emissions in scope must be paid for, including methane and nitrous oxide.",
          ),
        ),
        _buildNewsItem(
          Icons.speed,
          "CII",
          context.tr(
            "IMO'nun karbon yoğunluğu azaltım oranı 2027 için %13,625, 2030 için %21,5.",
            "The IMO carbon intensity reduction factor is 13.625% for 2027 and 21.5% for 2030.",
          ),
        ),
        _buildNewsItem(
          Icons.local_gas_station,
          "FuelEU Maritime",
          context.tr(
            "2025'ten beri AB limanlarına uğrayan 5.000 GT üzeri gemilerin yakıtına sera gazı yoğunluğu sınırı uygulanıyor.",
            "Since 2025, ships above 5,000 GT calling at EU ports face a limit on the greenhouse gas intensity of their fuel.",
          ),
        ),
      ],
    );
  }

  Widget _buildNewsItem(IconData icon, String title, String subtitle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9), // Açık gri/mavi tonu
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, color: const Color(0xFF0D1B2A), size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: accentText,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF4B5563),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
