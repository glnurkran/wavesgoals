import '../services/emissions.dart';

/// Skor belgesi için bir yılda gereken en az kayıtlı gün. Birkaç iyi günle
/// belge alınmasın diye konmuş WavesGoals kuralıdır, IMO'nun şartı değildir.
const int minCertificateDays = 30;

typedef ScorePoint = ({DateTime date, int score, CiiGrade grade});

/// Bir güne ait yakıt ve mesafe. Limanda geçen günlerde mesafe 0'dır; yakıtı
/// yıllık CII'ye yine de eklenir.
class DailyRecord {
  /// Saatsiz gün.
  final DateTime date;
  final FuelType fuel;
  final LngEngine engine;
  final double fuelTons;
  final double distanceNm;

  DailyRecord({
    required DateTime date,
    required this.fuel,
    required this.engine,
    required this.fuelTons,
    required this.distanceNm,
  }) : date = DateTime(date.year, date.month, date.day);

  bool get inPort => distanceNm == 0;

  double get co2 => co2Tons(fuel, fuelTons);

  double get ghg => etsGhgTons(fuel, fuelTons, engine: engine, year: date.year);

  bool sameValues(DailyRecord other) =>
      fuel == other.fuel &&
      engine == other.engine &&
      fuelTons == other.fuelTons &&
      distanceNm == other.distanceNm;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String().substring(0, 10),
    'fuel': fuel.id,
    'engine': engine.name,
    'fuelTons': fuelTons,
    'distanceNm': distanceNm,
  };

  /// Okunamayan kayıtta null döner; tek bozuk kayıt hesabı açılmaz yapmasın.
  static DailyRecord? tryParse(Map<String, dynamic> json) {
    final date = DateTime.tryParse(json['date'] as String? ?? '');
    final fuel = FuelType.byId(json['fuel'] as String?);
    final fuelTons = json['fuelTons'];
    final distanceNm = json['distanceNm'];
    if (date == null ||
        fuel == null ||
        fuelTons is! num ||
        distanceNm is! num) {
      return null;
    }
    return DailyRecord(
      date: date,
      fuel: fuel,
      engine:
          LngEngine.values.asNameMap()[json['engine']] ?? LngEngine.ottoMedium,
      fuelTons: fuelTons.toDouble(),
      distanceNm: distanceNm.toDouble(),
    );
  }
}

/// Bir yılın kayıtlarının toplamı.
class YearSummary {
  final int year;
  final List<DailyRecord> records;

  const YearSummary(this.year, this.records);

  double _sum(double Function(DailyRecord) value) =>
      records.fold(0, (total, record) => total + value(record));

  int get portDays => records.where((record) => record.inPort).length;
  double get fuelTons => _sum((record) => record.fuelTons);
  double get distanceNm => _sum((record) => record.distanceNm);
  double get co2 => _sum((record) => record.co2);
  double get ghg => _sum((record) => record.ghg);
}
