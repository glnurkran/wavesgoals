import '../l10n/app_language.dart';
import '../services/emissions.dart';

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

  /// Güvenlik listesinde işaretlenen maddeler (Türkçe metinleriyle).
  Set<String> completedChecks = {};

  /// Son girilen günlük verinin CII sonucu, olağan dışı olsa bile.
  CiiResult? rawDailyCii(int year) =>
      shipType == null ||
          capacity == null ||
          fuelType == null ||
          dailyFuelTons == null ||
          dailyDistanceNm == null
      ? null
      : calculateCii(
          shipType: shipType!,
          capacity: capacity!,
          fuel: fuelType!,
          fuelTons: dailyFuelTons!,
          distanceNm: dailyDistanceNm!,
          year: year,
        );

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
    'completedChecks': completedChecks.toList(),
  };

  void loadJson(Map<String, dynamic> json) {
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
    completedChecks = {...?(json['completedChecks'] as List?)?.cast<String>()};
  }

  // Verileri temizleme metodu (Çıkış yaparken kullanılır)
  void clear() => loadJson(const {});
}
