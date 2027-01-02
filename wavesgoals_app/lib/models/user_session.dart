import '../l10n/app_language.dart';
import '../services/emissions.dart';
import 'daily_record.dart';

/// Ana ekranda ne kadar ayrıntı gösterileceği; kayıtta seçilir, profilden
/// değiştirilir.
enum DetailLevel {
  simple,
  balanced,
  detailed;

  String get label => switch (this) {
    simple => tr('Sade', 'Simple'),
    balanced => tr('Dengeli', 'Balanced'),
    detailed => tr('Detaylı', 'Detailed'),
  };

  String get description => switch (this) {
    simple => tr(
      'Skor, emisyon, maliyet ve öneriler',
      'Score, emissions, cost and tips',
    ),
    balanced => tr(
      'Ek olarak A–E sınıf çizelgesi ve deniz sağlığı',
      'Adds the A–E rating scale and ocean health',
    ),
    detailed => tr(
      'Ek olarak hesap adımları ve regülasyon özeti',
      'Adds calculation steps and a regulation summary',
    ),
  };
}

class UserSession {
  static final UserSession _instance = UserSession._internal();

  factory UserSession() {
    return _instance;
  }

  UserSession._internal();

  /// Örnek veriyle gezilirken true; bu oturum cihaza yazılmaz.
  bool isDemo = false;

  String? imoNumber;
  String? email;
  String? shipName;
  ShipType? shipType;
  FuelType? fuelType;

  /// Yalnızca LNG'de kullanılır. Bilinmiyorsa en yüksek metan kaçağı varsayılır.
  LngEngine lngEngine = LngEngine.ottoMedium;
  double? capacity; // DWT, ro-ro ve yolcu gemilerinde GT
  DetailLevel? level;

  /// Ana ekrana en son girilen günlük değerler.
  double? dailyFuelTons;
  double? dailyDistanceNm;

  /// EU ETS maliyetinde kullanılan fiyat (€ / ton CO₂).
  double carbonPrice = defaultCarbonPrice;

  /// Tarihe göre sıralı; her gün için en çok bir kayıt.
  List<DailyRecord> records = [];

  DailyRecord? recordOn(DateTime date) => records
      .where(
        (record) => record.date == DateTime(date.year, date.month, date.day),
      )
      .firstOrNull;

  /// Aynı günün eski kaydının yerine geçer.
  void saveRecord(DailyRecord record) {
    removeRecord(record.date);
    records
      ..add(record)
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  void removeRecord(DateTime date) =>
      records.removeWhere((record) => record.date == date);

  YearSummary yearSummary(int year) => YearSummary(year, [
    for (final record in records)
      if (record.date.year == year) record,
  ]);

  CiiResult? _cii(double co2, double distanceNm, int year) =>
      shipType == null || capacity == null
      ? null
      : ciiFromCo2(
          shipType: shipType!,
          capacity: capacity!,
          co2: co2,
          distanceNm: distanceNm,
          year: year,
        );

  CiiResult? recordCii(DailyRecord record) =>
      _cii(record.co2, record.distanceNm, record.date.year);

  CiiResult? yearCii(YearSummary summary) =>
      _cii(summary.co2, summary.distanceNm, summary.year);

  /// Güvenlik listesinde işaretlenen maddeler (Türkçe metinleriyle).
  Set<String> completedChecks = {};

  /// Son girilen günlük verinin CII sonucu, olağan dışı olsa bile.
  CiiResult? rawDailyCii(int year) =>
      fuelType == null || dailyFuelTons == null || dailyDistanceNm == null
      ? null
      : _cii(co2Tons(fuelType!, dailyFuelTons!), dailyDistanceNm!, year);

  /// Skor olarak gösterilebilecek sonuç; veriler tutarsızsa null.
  CiiResult? dailyCii(int year) {
    final cii = rawDailyCii(year);
    return cii != null && cii.plausible ? cii : null;
  }

  Map<String, dynamic> toJson() => {
    'imoNumber': imoNumber,
    'email': email,
    'shipName': shipName,
    'shipType': shipType?.name,
    'fuelType': fuelType?.id,
    'lngEngine': lngEngine.name,
    'capacity': capacity,
    'level': level?.name,
    'dailyFuelTons': dailyFuelTons,
    'dailyDistanceNm': dailyDistanceNm,
    'carbonPrice': carbonPrice,
    'records': [for (final record in records) record.toJson()],
    'completedChecks': completedChecks.toList(),
  };

  void loadJson(Map<String, dynamic> json) {
    isDemo = false;
    imoNumber = json['imoNumber'] as String?;
    email = json['email'] as String?;
    shipName = json['shipName'] as String?;
    shipType = ShipType.values.asNameMap()[json['shipType']];
    fuelType = FuelType.byId(json['fuelType'] as String?);
    lngEngine =
        LngEngine.values.asNameMap()[json['lngEngine']] ?? LngEngine.ottoMedium;
    capacity = (json['capacity'] as num?)?.toDouble();
    level = DetailLevel.values.asNameMap()[json['level']];
    dailyFuelTons = (json['dailyFuelTons'] as num?)?.toDouble();
    dailyDistanceNm = (json['dailyDistanceNm'] as num?)?.toDouble();
    carbonPrice =
        (json['carbonPrice'] as num?)?.toDouble() ?? defaultCarbonPrice;
    records = [
      for (final item in json['records'] as List? ?? const [])
        ?DailyRecord.tryParse(item as Map<String, dynamic>),
    ];
    completedChecks = {...?(json['completedChecks'] as List?)?.cast<String>()};
  }

  // Verileri temizleme metodu (Çıkış yaparken kullanılır)
  void clear() => loadJson(const {});
}
