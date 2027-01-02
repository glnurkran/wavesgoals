import '../l10n/app_language.dart';
import '../utils/format.dart';
import 'emissions.dart';

/// Kullanıcının bir senaryoda seçtiği ayarlar.
class ScenarioPlan {
  /// Standart hıza göre değişim (%); eksi değer yavaşlamadır.
  final int speedPercent;
  final FuelType fuel;
  final LngEngine engine;

  const ScenarioPlan({
    this.speedPercent = 0,
    this.fuel = FuelType.hfo,
    this.engine = LngEngine.ottoMedium,
  });

  double get speedFactor => 1 + speedPercent / 100;

  /// "%9 yavaş · HFO" gibi kısa anlatım.
  String describe({required bool withFuel}) {
    final amount = formatPercent(speedPercent.abs().toDouble());
    final speed = speedPercent == 0
        ? tr('Standart hız', 'Standard speed')
        : speedPercent < 0
        ? tr('$amount yavaş', '$amount slower')
        : tr('$amount hızlı', '$amount faster');
    return [
      speed,
      if (withFuel) fuel.name,
      if (withFuel && fuel == FuelType.lng) engine.label,
    ].join(' · ');
  }
}

/// Bir hedefin sonucu: ne istendi, ne çıktı, tuttu mu?
typedef ScenarioGoal = ({String label, String result, bool met});

typedef ScenarioResult = ({
  List<ScenarioGoal> goals,

  /// Sonucun hesabı: başlık ve formül.
  List<(String, String)> steps,
});

/// Gerçek formüllerle çözülen alıştırma. Gemiler örnektir; yıl ve karbon
/// fiyatı sabittir ki çözüm zamanla değişmesin.
enum Scenario {
  midYear,
  deadline,
  fuelSwitch;

  static const year = 2027;
  static const _capacity = 60000.0;

  /// Standart hızda bir günlük yol (deniz mili) ve yakıt (ton HFO).
  static const _dailyDistance = 320.0;
  static const _dailyFuel = 31.0;

  String get title => switch (this) {
    midYear => tr('Yılı C ile bitirin', 'Finish the year in class C'),
    deadline => tr('Zamanında ve bütçede varın', 'Arrive on time and budget'),
    fuelSwitch => tr('Doğru yakıtı seçin', 'Choose the right fuel'),
  };

  String get brief => switch (this) {
    midYear => tr(
      '60.000 DWT dökme yük gemisi, ilk 180 günü D sınıfında tamamladı. Kalan 185 gün için hızı belirleyin.',
      'A 60,000 DWT bulk carrier completed the first 180 days in class D. Set the speed for the remaining 185 days.',
    ),
    deadline => tr(
      'AB dışından AB limanına 6.000 deniz millik sefer. Karbon fiyatı ton başına 85 €.',
      'A 6,000 nm voyage from outside the EU to an EU port. The carbon price is €85 per tonne.',
    ),
    fuelSwitch => tr(
      'HFO kullanan geminin sera gazı emisyonunu azaltın. Hız en fazla %5 düşürülebilir.',
      'Cut the greenhouse gas emissions of a ship using HFO. Speed can be reduced by at most 5%.',
    ),
  };

  /// Başarıdan sonra yazılan tek cümlelik sonuç.
  String get lesson => switch (this) {
    midYear => tr(
      'Yılın ilk yarısı ortalamada kalır; önlem ne kadar geç alınırsa o kadar fazla yavaşlamak gerekir.',
      'The first half of the year stays in the average; the later you act, the more you must slow down.',
    ),
    deadline => tr(
      'Yavaşlamak yakıtı hızın karesiyle, maliyeti de aynı oranda düşürür; bedeli uzayan seferdir.',
      'Slowing down cuts fuel with the square of speed and cost in proportion; the price is a longer voyage.',
    ),
    fuelSwitch => tr(
      "LNG'nin yararı motora bağlıdır: kaçan metan, CO₂ kazancının büyük kısmını silebilir.",
      'The benefit of LNG depends on the engine: escaping methane can erase most of the CO₂ gain.',
    ),
  };

  int get minSpeedPercent => this == fuelSwitch ? -5 : -25;
  int get maxSpeedPercent => this == fuelSwitch ? 0 : 10;
  bool get choosesFuel => this == fuelSwitch;

  ScenarioResult evaluate(ScenarioPlan plan) => switch (this) {
    midYear => _midYear(plan),
    deadline => _deadline(plan),
    fuelSwitch => _fuelSwitch(plan),
  };

  ScenarioResult _midYear(ScenarioPlan plan) {
    const past = 180;
    const left = 185;
    final factor = plan.speedFactor;
    // Günlük yol hızla, günlük yakıt hızın küpüyle değişir.
    final leftDistance = left * _dailyDistance * factor;
    final leftFuel = left * _dailyFuel * factor * factor * factor;
    final distance = past * _dailyDistance + leftDistance;
    final fuel = past * _dailyFuel + leftFuel;
    final planned = (past + left) * _dailyDistance;
    final cii = calculateCii(
      shipType: ShipType.bulkCarrier,
      capacity: _capacity,
      fuel: FuelType.hfo,
      fuelTons: fuel,
      distanceNm: distance,
      year: year,
    )!;
    final share = distance / planned * 100;
    return (
      goals: [
        (
          label: tr('Yıllık sınıf C veya üzeri', 'Annual class C or above'),
          result: cii.grade.label,
          met: cii.grade.compliant,
        ),
        (
          label: tr(
            'Planlanan yolun en az ${formatPercent(94)} kadarı',
            'At least ${formatPercent(94)} of the planned distance',
          ),
          result: formatPercent(share, decimals: 1),
          met: share >= 94,
        ),
      ],
      steps: [
        (
          tr('Yıllık yakıt', 'Annual fuel'),
          '${_n(past * _dailyFuel)} + ${_n(leftFuel)} = ${_n(fuel)} ${_ton()}',
        ),
        (
          tr('Yıllık mesafe', 'Annual distance'),
          '${_n(past * _dailyDistance)} + ${_n(leftDistance)} = ${_n(distance)} ${_mile()}',
        ),
        (
          tr('Gemi ÷ gereken CII', 'Attained ÷ required CII'),
          '${_n(cii.attained, 2)} ÷ ${_n(cii.required, 2)} = ${_n(cii.attained / cii.required, 3)} (C ≤ ${_n(cii.bounds[2], 2)})',
        ),
      ],
    );
  }

  ScenarioResult _deadline(ScenarioPlan plan) {
    const distance = 6000.0;
    const standardDays = distance / _dailyDistance;
    const standardFuel = standardDays * _dailyFuel;
    final factor = plan.speedFactor;
    final days = standardDays / factor;
    final fuel = standardFuel * factor * factor;
    final ghg = etsGhgTons(FuelType.hfo, fuel, engine: plan.engine, year: year);
    final cost = etsCost(ghg, VoyageScope.toOrFromEu, year, defaultCarbonPrice);
    return (
      goals: [
        (
          label: tr(
            'EU ETS maliyeti en fazla ${_n(55000)} €',
            'EU ETS cost of at most €${_n(55000)}',
          ),
          result: '${_n(cost)} €',
          met: cost <= 55000,
        ),
        (
          label: tr('Varış en geç 23 günde', 'Arrival within 23 days'),
          result: tr('${_n(days, 1)} gün', '${_n(days, 1)} days'),
          met: days <= 23,
        ),
      ],
      steps: [
        (
          tr('Yakıt', 'Fuel'),
          '${_n(standardFuel)} × ${_n(factor, 2)}² = ${_n(fuel)} ${_ton()}',
        ),
        (
          tr('EU ETS maliyeti', 'EU ETS cost'),
          '${_n(ghg)} ${_ton()} CO₂e × ${formatPercent(50)} × ${_n(defaultCarbonPrice)} € = ${_n(cost)} €',
        ),
        (
          tr('Süre', 'Duration'),
          '${_n(standardDays, 1)} ÷ ${_n(factor, 2)} = ${tr('${_n(days, 1)} gün', '${_n(days, 1)} days')}',
        ),
      ],
    );
  }

  ScenarioResult _fuelSwitch(ScenarioPlan plan) {
    final factor = plan.speedFactor;
    final before = etsGhgTons(
      FuelType.hfo,
      _dailyFuel,
      engine: plan.engine,
      year: year,
    );
    // Aynı yol için karşılaştırılır; yakıt hızın karesiyle değişir.
    final tons =
        equivalentFuelTons(FuelType.hfo, _dailyFuel, plan.fuel) *
        factor *
        factor;
    final after = etsGhgTons(plan.fuel, tons, engine: plan.engine, year: year);
    final cut = (1 - after / before) * 100;
    return (
      goals: [
        (
          label: tr(
            'Sera gazı en az ${formatPercent(20)} azalmalı',
            'Cut greenhouse gases by at least ${formatPercent(20)}',
          ),
          result: formatPercent(cut, decimals: 1),
          met: cut >= 20,
        ),
      ],
      steps: [
        (
          tr('Aynı yol için yakıt', 'Fuel for the same distance'),
          '${_n(tons, 1)} ${_ton()} ${plan.fuel.name}',
        ),
        if (plan.fuel == FuelType.lng)
          (
            tr('Motordan kaçan metan', 'Methane slip'),
            '${formatPercent(plan.engine.slipPercent, decimals: 1)} × 28 ${tr('(CO₂ karşılığı)', '(CO₂ equivalent)')}',
          ),
        (
          tr('Sera gazı (CO₂e)', 'Greenhouse gases (CO₂e)'),
          '${_n(before, 1)} → ${_n(after, 1)} ${_ton()}',
        ),
      ],
    );
  }
}

String _n(double value, [int decimals = 0]) =>
    formatNumber(value, decimals: decimals);
String _ton() => tr('ton', 't');
String _mile() => tr('deniz mili', 'nm');
