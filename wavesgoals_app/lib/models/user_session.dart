import '../l10n/app_language.dart';
import '../services/emissions.dart';
import 'daily_record.dart';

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

  /// Günlük kayıt özelliğinden önce açılmış hesaplarda son girilen değerler;
  /// ilk kayıt formunu doldurur.
  double? dailyFuelTons;
  double? dailyDistanceNm;

  /// Çözülen senaryoların adları.
  Set<String> solvedScenarios = {};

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

  /// Kaydı olan yıllar, en yenisi önce.
  List<int> get recordYears =>
      {for (final record in records) record.date.year}.toList()
        ..sort((a, b) => b.compareTo(a));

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

  /// Tek günün sonucu; olağan dışı olabilir, bkz. [CiiResult.plausible].
  CiiResult? recordCii(DailyRecord record) =>
      _cii(record.co2, record.distanceNm, record.date.year);

  /// Yıllık sonuç; hesaplanamıyorsa veya kayıtlar tutarsızsa null.
  CiiResult? yearCii(YearSummary summary) {
    final cii = _cii(summary.co2, summary.distanceNm, summary.year);
    return cii != null && cii.plausible ? cii : null;
  }

  /// Özette ve belgede ilk açılan yıl. Yıl başında yeni yılın kaydı azdır;
  /// belgeye yetecek günü olan en yeni yıl, yoksa son yıl seçilir.
  int get mainYear =>
      recordYears
          .where(
            (year) => yearSummary(year).records.length >= minCertificateDays,
          )
          .firstOrNull ??
      recordYears.firstOrNull ??
      DateTime.now().year;

  /// Denizde geçen son gün; analiz buradan başlar.
  DailyRecord? get lastSeaRecord =>
      records.where((record) => !record.inPort).lastOrNull;

  /// Skoru hesaplanabilen günler, tarihe göre.
  List<ScorePoint> get scorePoints => [
    for (final record in records)
      if (recordCii(record) case final cii? when cii.plausible)
        (date: record.date, score: cii.score, grade: cii.grade),
  ];

  /// Güvenlik listesinde işaretlenen maddeler (Türkçe metinleriyle).
  Set<String> completedChecks = {};

  Map<String, dynamic> toJson() => {
    'imoNumber': imoNumber,
    'email': email,
    'shipName': shipName,
    'shipType': shipType?.name,
    'fuelType': fuelType?.id,
    'lngEngine': lngEngine.name,
    'capacity': capacity,
    'dailyFuelTons': dailyFuelTons,
    'dailyDistanceNm': dailyDistanceNm,
    'carbonPrice': carbonPrice,
    'records': [for (final record in records) record.toJson()],
    'completedChecks': completedChecks.toList(),
    'solvedScenarios': solvedScenarios.toList(),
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
    dailyFuelTons = (json['dailyFuelTons'] as num?)?.toDouble();
    dailyDistanceNm = (json['dailyDistanceNm'] as num?)?.toDouble();
    carbonPrice =
        (json['carbonPrice'] as num?)?.toDouble() ?? defaultCarbonPrice;
    records = [
      for (final item in json['records'] as List? ?? const [])
        ?DailyRecord.tryParse(item as Map<String, dynamic>),
    ];
    completedChecks = {...?(json['completedChecks'] as List?)?.cast<String>()};
    solvedScenarios = {...?(json['solvedScenarios'] as List?)?.cast<String>()};
  }

  // Verileri temizleme metodu (Çıkış yaparken kullanılır)
  void clear() => loadJson(const {});
}

/// Gemi, [summary] yılının kayıtlarıyla skor belgesi alabilir mi?
bool canIssueCertificate(YearSummary summary) =>
    summary.records.length >= minCertificateDays &&
    (UserSession().yearCii(summary)?.grade.compliant ?? false);

/// Yıllık sınıf yoksa nedeni.
String missingClassReason(YearSummary summary) {
  final session = UserSession();
  final type = session.shipType;
  if (type == null || (type.hasCii && session.capacity == null)) {
    return tr(
      'Yıllık sınıf için gemi bilgilerini girin.',
      'Enter the ship details to get an annual class.',
    );
  }
  if (type == ShipType.other) {
    return tr(
      'Bu gemi türü için CII hesaplanamıyor.',
      'CII cannot be calculated for this ship type.',
    );
  }
  if (!type.hasCii) {
    return tr(
      'CII bu gemi türüne uygulanmaz.',
      'CII does not apply to this ship type.',
    );
  }
  if (type.capacityUnit == 'GT' && session.capacity! < 5000) {
    return tr(
      'CII 5.000 GT altındaki gemilere uygulanmaz.',
      'CII does not apply to ships under 5,000 GT.',
    );
  }
  if (summary.distanceNm == 0) {
    return tr(
      'Yıllık sınıf için denizde geçen en az bir gün gerekir.',
      'An annual class needs at least one day at sea.',
    );
  }
  return tr(
    'Toplam yakıt ve mesafe uyumsuz; kayıtları kontrol edin.',
    'Total fuel and distance do not match; check the records.',
  );
}
