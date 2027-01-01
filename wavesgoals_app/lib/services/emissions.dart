import 'dart:math';

import '../l10n/app_language.dart';

/// Emisyon, CII ve EU ETS hesapları. Dashboard ve Analitik ekranları aynı
/// fonksiyonları kullanır; aynı girdiler her yerde aynı sonucu verir.
///
/// Kaynaklar:
/// - CII referans çizgileri: IMO MEPC.353(78), Tablo 1
/// - A–E sınıf sınırları: IMO MEPC.354(78), Tablo 1
/// - Yıllık azaltım oranları: IMO MEPC.338(76) ve MEPC.400(83)
/// - EU ETS için CH₄, N₂O ve metan kaçağı: (AB) 2015/757 Ek I
/// - Yakıt katsayıları: IMO MEPC.391(81) Ek 2; metanol için MEPC.308(73)

class FuelType {
  /// Kayıtlarda kullanılan, dilden bağımsız ad.
  final String id;
  final String _turkishName;
  final String _englishName;

  /// Yanan ton yakıt başına ton CO₂.
  final double co2Factor;

  /// Alt ısıl değer (MJ/kg).
  final double lowerHeatingValue;

  const FuelType._(
    this.id,
    this._turkishName,
    this._englishName,
    this.co2Factor,
    this.lowerHeatingValue,
  );

  String get name => tr(_turkishName, _englishName);

  static const hfo = FuelType._('hfo', 'HFO', 'HFO', 3.114, 40.2);
  static const mgo = FuelType._('mgo', 'MGO / MDO', 'MGO / MDO', 3.206, 42.7);

  /// Motordan kaçan metan için bkz. [LngEngine].
  static const lng = FuelType._('lng', 'LNG', 'LNG', 2.750, 48.0);
  static const methanol = FuelType._(
    'methanol',
    'Metanol',
    'Methanol',
    1.375,
    19.9,
  );

  static const values = [hfo, mgo, lng, methanol];

  static FuelType? byId(String? id) =>
      values.where((fuel) => fuel.id == id).firstOrNull;
}

/// LNG motorlarından yanmadan kaçan metan; yakıt kütlesinin yüzdesi olarak
/// (AB) 2015/757 Ek I'deki varsayılan değerler.
enum LngEngine {
  ottoMedium('Otto, orta devirli', 'Otto, medium speed', 3.1),
  ottoSlow('Otto, düşük devirli', 'Otto, slow speed', 1.7),
  dieselSlow('Dizel, düşük devirli', 'Diesel, slow speed', 0.2),
  leanBurn('Yalnızca gaz (LBSI)', 'Gas only (LBSI)', 2.6);

  final String _turkish;
  final String _english;
  final double slipPercent;

  const LngEngine(this._turkish, this._english, this.slipPercent);

  String get label => tr(_turkish, _english);
}

/// CII referans çizgisi (a · kapasite^-c) ve sınıf sınırları.
class CiiParameters {
  final double a;
  final double c;

  /// A/B, B/C, C/D ve D/E sınırları; gereken CII'nin katı olarak.
  final List<double> bounds;

  /// Referans çizgisinde kullanılan en yüksek kapasite.
  final double? maxCapacity;

  const CiiParameters(this.a, this.c, this.bounds, {this.maxCapacity});

  double reference(double capacity) =>
      a * pow(min(capacity, maxCapacity ?? capacity), -c);
}

enum ShipType {
  bulkCarrier('Dökme Yük Gemisi', 'Bulk Carrier', 'DWT'),
  tanker('Tanker', 'Tanker', 'DWT'),
  container('Konteyner Gemisi', 'Container Ship', 'DWT'),
  generalCargo('Genel Kargo Gemisi', 'General Cargo Ship', 'DWT'),
  roRoCargo('Ro-Ro Kargo Gemisi', 'Ro-Ro Cargo Ship', 'GT'),
  roRoPassenger('Feribot (Ro-Ro Yolcu)', 'Ferry (Ro-Ro Passenger)', 'GT'),
  cruise('Kruvaziyer', 'Cruise Ship', 'GT'),
  tug('Römorkör', 'Tug', null),
  fishing('Balıkçı Gemisi', 'Fishing Vessel', null),
  other('Diğer', 'Other', null);

  final String _turkish;
  final String _english;

  /// CII'de kullanılan kapasite birimi; null ise CII hesaplanmaz.
  final String? capacityUnit;

  const ShipType(this._turkish, this._english, this.capacityUnit);

  String get label => tr(_turkish, _english);

  bool get hasCii => capacityUnit != null;

  /// EU ETS 5.000 GT altını, römorkörleri ve balıkçı gemilerini kapsamaz.
  /// DWT ile girilen gemilerin GT'si bilinmediği için kapsamda sayılırlar.
  bool etsApplies(double? capacity) =>
      this != tug &&
      this != fishing &&
      !(capacityUnit == 'GT' && capacity != null && capacity < 5000);

  CiiParameters? ciiParameters(double capacity) => switch (this) {
    bulkCarrier => const CiiParameters(4745, 0.622, [
      0.86,
      0.94,
      1.06,
      1.18,
    ], maxCapacity: 279000),
    tanker => const CiiParameters(5247, 0.610, [0.82, 0.93, 1.08, 1.28]),
    container => const CiiParameters(1984, 0.489, [0.83, 0.94, 1.07, 1.19]),
    generalCargo =>
      capacity >= 20000
          ? const CiiParameters(31948, 0.792, [0.83, 0.94, 1.06, 1.19])
          : const CiiParameters(588, 0.3885, [0.83, 0.94, 1.06, 1.19]),
    roRoCargo => const CiiParameters(1967, 0.485, [0.76, 0.89, 1.08, 1.27]),
    roRoPassenger => const CiiParameters(2023, 0.460, [0.76, 0.92, 1.14, 1.30]),
    cruise => const CiiParameters(930, 0.383, [0.87, 0.95, 1.06, 1.16]),
    tug || fishing || other => null,
  };
}

/// IMO'nun 2019 referansına göre yıllık azaltım oranı (%). 2030 sonrası henüz
/// belirlenmediği için son bilinen oran kullanılır.
double ciiReductionPercent(int year) => const {
  2023: 5.0,
  2024: 7.0,
  2025: 9.0,
  2026: 11.0,
  2027: 13.625,
  2028: 16.25,
  2029: 18.875,
  2030: 21.5,
}[year.clamp(2023, 2030)]!;

enum CiiGrade {
  a('A', 'Çok iyi', 'Very good', 85, 100),
  b('B', 'İyi', 'Good', 70, 84),
  c('C', 'Yeterli', 'Adequate', 50, 69),
  d('D', 'Geliştirilmeli', 'Needs improvement', 30, 49),
  e('E', 'Yetersiz', 'Poor', 0, 29);

  final String label;
  final String _turkish;
  final String _english;
  final int minScore;
  final int maxScore;

  const CiiGrade(
    this.label,
    this._turkish,
    this._english,
    this.minScore,
    this.maxScore,
  );

  String get description => tr(_turkish, _english);

  /// C ve üzeri, gemiden istenen karbon yoğunluğunu karşılar.
  bool get compliant => index <= c.index;
}

class CiiResult {
  /// Gerçekleşen ve gereken karbon yoğunluğu (g CO₂ / kapasite · deniz mili).
  final double attained;
  final double required;
  final CiiGrade grade;

  /// Marine Impact Score: sınıfın puan aralığındaki konum (0–100).
  final int score;

  /// Yıllık azaltım uygulanmadan önceki referans değer.
  final double reference;

  /// A/B, B/C, C/D ve D/E sınırları; gereken CII'nin katı olarak.
  final List<double> bounds;

  /// [target] sınıfına girmek için yakıtın azaltılması gereken oran (0–1).
  /// Gemi zaten o sınıfta veya daha iyiyse 0.
  double reductionFor(CiiGrade target) =>
      max(0, 1 - bounds[target.index] * required / attained);

  /// Aynı mesafede yakıt [factor] katına inerse çıkacak sınıf.
  CiiGrade gradeAt(double factor) =>
      _gradeOf(attained * factor / required, bounds);

  /// Gerçek bir günde görülebilecek aralık. Dışındaysa yakıt, mesafe veya
  /// kapasite yanlış yazılmıştır ya da gemi günün çoğunu limanda geçirmiştir.
  bool get plausible {
    final ratio = attained / required;
    return ratio >= 0.2 && ratio <= 5;
  }

  const CiiResult({
    required this.attained,
    required this.required,
    required this.grade,
    required this.score,
    required this.reference,
    required this.bounds,
  });
}

double co2Tons(FuelType fuel, double fuelTons) => fuelTons * fuel.co2Factor;

/// EU ETS'nin o yıl saydığı sera gazı (ton CO₂ eşdeğeri): 2026'dan önce
/// yalnızca CO₂, sonra metan (CH₄) ve azot oksit (N₂O) da.
double etsGhgTons(
  FuelType fuel,
  double fuelTons, {
  required LngEngine engine,
  required int year,
}) {
  if (year < 2026) return co2Tons(fuel, fuelTons);
  // Küresel ısınma potansiyelleri: CH₄ 28, N₂O 265 ((AB) 2020/1044).
  // Metanolün değerleri ölçülmediği için yönetmelik HFO'nunkini kullandırır.
  final isLng = fuel == FuelType.lng;
  final slip = isLng ? engine.slipPercent / 100 : 0.0;
  final burned =
      fuel.co2Factor +
      28 * (isLng ? 0 : 0.00005) +
      265 * (isLng ? 0.00011 : 0.00018);
  return fuelTons * ((1 - slip) * burned + slip * 28);
}

/// Bir günde girilebilecek en yüksek değerler. En büyük gemiler bile bunlara
/// ulaşmaz; üzeri yazım hatasıdır.
const double maxDailyFuelTons = 500;
const double maxDailyDistanceNm = 1000;

CiiGrade _gradeOf(double ratio, List<double> bounds) {
  final index = bounds.indexWhere((bound) => ratio <= bound);
  return index == -1 ? CiiGrade.e : CiiGrade.values[index];
}

/// Tek yakıtla yapılan yol için CII. Uygulanmayan gemilerde null döner.
CiiResult? calculateCii({
  required ShipType shipType,
  required double capacity,
  required FuelType fuel,
  required double fuelTons,
  required double distanceNm,
  required int year,
}) => ciiFromCo2(
  shipType: shipType,
  capacity: capacity,
  co2: co2Tons(fuel, fuelTons),
  distanceNm: distanceNm,
  year: year,
);

/// CII uygulanmayan gemi tiplerinde, 5.000 GT altında ve yol gidilmemişse
/// null döner. Yıllık hesapta [co2] ve [distanceNm] yılın toplamıdır.
CiiResult? ciiFromCo2({
  required ShipType shipType,
  required double capacity,
  required double co2,
  required double distanceNm,
  required int year,
}) {
  final parameters = shipType.ciiParameters(capacity);
  if (parameters == null || distanceNm <= 0) return null;
  if (shipType.capacityUnit == 'GT' && capacity < 5000) return null;

  final attained = co2 * 1e6 / (capacity * distanceNm);
  final reference = parameters.reference(capacity);
  final required = reference * (1 - ciiReductionPercent(year) / 100);
  final ratio = attained / required;

  final bounds = parameters.bounds;
  final grade = _gradeOf(ratio, bounds);

  // Uç sınıflarda puan, sınırın yarısında 100'e ve iki katında 0'a ulaşır.
  final best = grade == CiiGrade.a ? bounds.first / 2 : bounds[grade.index - 1];
  final worst = grade == CiiGrade.e ? bounds.last * 2 : bounds[grade.index];
  final position = ((worst - ratio) / (worst - best)).clamp(0.0, 1.0);
  final top = grade == CiiGrade.a ? 100 : grade.maxScore + 1;
  final score = (grade.minScore + position * (top - grade.minScore))
      .floor()
      .clamp(grade.minScore, grade.maxScore);

  return CiiResult(
    attained: attained,
    required: required,
    grade: grade,
    score: score,
    reference: reference,
    bounds: bounds,
  );
}

/// Karbon fiyatının başlangıç değeri (€ / ton CO₂). Piyasa fiyatı her gün
/// değiştiği için kullanıcı profilden değiştirebilir.
const double defaultCarbonPrice = 85;

enum VoyageScope {
  insideEu('AB limanları arası', 'Between EU ports', 1),
  toOrFromEu('AB ile AB dışı arası', 'Between EU and non-EU ports', 0.5),
  outsideEu('AB dışı limanlar arası', 'Between non-EU ports', 0);

  final String _turkish;
  final String _english;

  /// Emisyonun EU ETS kapsamına giren payı.
  final double share;

  const VoyageScope(this._turkish, this._english, this.share);

  String get label => tr(_turkish, _english);
}

/// Emisyonun o yıl için teslim edilmesi gereken payı.
double etsPhaseIn(int year) => switch (year) {
  < 2024 => 0,
  2024 => 0.4,
  2025 => 0.7,
  _ => 1,
};

/// [ghgTons]: [etsGhgTons] sonucu.
double etsCost(
  double ghgTons,
  VoyageScope scope,
  int year,
  double carbonPrice,
) => ghgTons * scope.share * etsPhaseIn(year) * carbonPrice;

/// Aynı mesafede yakıt tüketimi kabaca hızın karesiyle değişir.
enum SpeedStrategy {
  standard('Standart hız', 'Standard speed', 1),
  eco('Ekonomik (%10 yavaş)', 'Eco (10% slower)', 0.9),
  fast('Hızlı (%10 hızlı)', 'Fast (10% faster)', 1.1);

  final String _turkish;
  final String _english;
  final double speedFactor;

  const SpeedStrategy(this._turkish, this._english, this.speedFactor);

  String get label => tr(_turkish, _english);

  double get fuelFactor => speedFactor * speedFactor;
  double get durationFactor => 1 / speedFactor;
}

/// Aynı enerjiyi başka bir yakıtla elde etmek için gereken miktar (ton).
double equivalentFuelTons(FuelType from, double tons, FuelType to) =>
    tons * from.lowerHeatingValue / to.lowerHeatingValue;
