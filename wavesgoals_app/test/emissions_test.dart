import 'package:flutter_test/flutter_test.dart';
import 'package:wavesgoals/l10n/app_language.dart';
import 'package:wavesgoals/services/emissions.dart';
import 'package:wavesgoals/utils/format.dart';

const hfo = FuelType.hfo;

/// Gerçekleşen/gereken oranı [ratio] olacak şekilde yakıt seçer.
CiiResult ciiForRatio(ShipType type, double capacity, double ratio) {
  CiiResult run(double tons) => calculateCii(
    shipType: type,
    capacity: capacity,
    fuel: hfo,
    fuelTons: tons,
    distanceNm: 300,
    year: 2026,
  )!;
  final unit = run(1);
  return run(ratio * unit.required / unit.attained);
}

void main() {
  test('CII elle hesaplanan örnekle aynı', () {
    // 4745 · 60000^-0,622 = 5,0603; 2026 için %11 azaltımla 4,5037.
    // 30 t · 3,114 · 10^6 / (60000 · 320) = 4,8656 → oran 1,0804 → D.
    final cii = calculateCii(
      shipType: ShipType.bulkCarrier,
      capacity: 60000,
      fuel: hfo,
      fuelTons: 30,
      distanceNm: 320,
      year: 2026,
    )!;
    expect(cii.attained, closeTo(4.8656, 0.001));
    expect(cii.required, closeTo(4.5037, 0.01));
    expect(cii.grade, CiiGrade.d);
  });

  test(
    'Sınıflar resmi sınırlarda değişir (dökme yük: 0,86/0,94/1,06/1,18)',
    () {
      for (final (ratio, grade) in [
        (0.3, CiiGrade.a),
        (0.855, CiiGrade.a),
        (0.865, CiiGrade.b),
        (0.9, CiiGrade.b), // MEPC.354(78) örneği: gereken 10, gerçekleşen 9 → B
        (0.945, CiiGrade.c),
        (1.055, CiiGrade.c),
        (1.065, CiiGrade.d),
        (1.185, CiiGrade.e),
        (9.0, CiiGrade.e),
      ]) {
        final cii = ciiForRatio(ShipType.bulkCarrier, 60000, ratio);
        expect(cii.grade, grade, reason: '$ratio');
        expect(
          cii.score,
          inInclusiveRange(grade.minScore, grade.maxScore),
          reason: '$ratio',
        );
      }
    },
  );

  test('Daha çok yakıt puanı hiçbir gemi türünde yükseltmez', () {
    for (final type in ShipType.values.where((type) => type.hasCii)) {
      var previous = 101;
      for (var ratio = 0.2; ratio < 3; ratio += 0.01) {
        final score = ciiForRatio(type, 30000, ratio).score;
        expect(score, lessThanOrEqualTo(previous), reason: '$type $ratio');
        previous = score;
      }
      expect(previous, 0);
    }
  });

  test('CII uygulanmayan gemilere sınıf verilmez', () {
    for (final (type, capacity) in [
      (ShipType.tug, 6000.0),
      (ShipType.fishing, 6000.0),
      (ShipType.other, 6000.0),
      (ShipType.cruise, 4999.0),
    ]) {
      final cii = calculateCii(
        shipType: type,
        capacity: capacity,
        fuel: hfo,
        fuelTons: 10,
        distanceNm: 200,
        year: 2026,
      );
      expect(cii, isNull, reason: '$type');
    }
  });

  test('EU ETS maliyeti sefer kapsamına ve yıla göre değişir', () {
    expect(etsCost(100, VoyageScope.insideEu, 2026, 85), 8500);
    expect(etsCost(100, VoyageScope.toOrFromEu, 2026, 85), 4250);
    expect(etsCost(100, VoyageScope.outsideEu, 2026, 85), 0);
    expect(etsCost(100, VoyageScope.insideEu, 2025, 85), closeTo(5950, 0.01));
    expect(etsCost(100, VoyageScope.insideEu, 2027, 85), 8500);
  });

  test('EU ETS 5.000 GT altını ve muaf gemileri kapsamaz', () {
    expect(ShipType.roRoPassenger.etsApplies(3000), isFalse);
    expect(ShipType.roRoPassenger.etsApplies(5000), isTrue);
    expect(ShipType.bulkCarrier.etsApplies(3000), isTrue); // DWT, GT değil
    expect(ShipType.tug.etsApplies(null), isFalse);
    expect(ShipType.fishing.etsApplies(null), isFalse);
  });

  test("CO₂ eşdeğeri (AB) 2015/757 Ek I'e göre hesaplanır", () {
    double ghg(FuelType fuel, {LngEngine? engine, int year = 2026}) =>
        etsGhgTons(
          fuel,
          100,
          engine: engine ?? LngEngine.ottoMedium,
          year: year,
        );
    // 3,114 + 28 · 0,00005 + 265 · 0,00018 = 3,1631
    expect(ghg(hfo), closeTo(316.31, 0.001));
    expect(ghg(FuelType.methanol), closeTo(142.41, 0.001));
    // 0,969 · (2,750 + 265 · 0,00011) + 0,031 · 28 = 3,56100
    expect(ghg(FuelType.lng), closeTo(356.0996, 0.001));
    // 0,998 · 2,77915 + 0,002 · 28 = 2,82959
    expect(
      ghg(FuelType.lng, engine: LngEngine.dieselSlow),
      closeTo(282.9592, 0.001),
    );
    expect(ghg(FuelType.lng, year: 2025), closeTo(275, 0.001));
  });

  test('Olağan dışı yakıt ve mesafe skor sayılmaz', () {
    for (final (ratio, plausible) in [
      (0.0004, false),
      (0.19, false),
      (0.25, true),
      (1.0, true),
      (4.9, true),
      (5.1, false),
    ]) {
      expect(
        ciiForRatio(ShipType.bulkCarrier, 60000, ratio).plausible,
        plausible,
        reason: '$ratio',
      );
    }
  });

  test('Yakıtlar eşit enerjide kıyaslanır', () {
    const methanol = FuelType.methanol;
    final tons = equivalentFuelTons(hfo, 100, methanol);
    expect(tons, closeTo(202.0, 0.1)); // iki kat yakıt
    expect(co2Tons(methanol, tons), closeTo(277.8, 0.1)); // HFO: 311,4
  });

  test('İngilizce sayı biçimi', () {
    appLanguage.value = AppLanguage.en;
    addTearDown(() => appLanguage.value = AppLanguage.tr);
    expect(formatNumber(12345.6, decimals: 1), '12,345.6');
    expect(formatPercent(11.3, decimals: 1), '11.3%');
    expect(formatInput(60.5), '60.5');
  });

  test('Türkçe sayı biçimi', () {
    expect(formatPercent(11.3, decimals: 1), '%11,3');
    expect(formatNumber(12345.6, decimals: 1), '12.345,6');
    expect(formatNumber(999), '999');
    expect(formatNumber(-1509.3), '-1.509');
    expect(formatNumber(-0.01), '0');
    expect(formatInput(60000), '60000');
    expect(formatInput(60.5), '60,5');
  });
}
