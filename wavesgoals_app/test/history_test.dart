import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wavesgoals/models/daily_record.dart';
import 'package:wavesgoals/models/user_session.dart';
import 'package:wavesgoals/screens/dashboard_screen.dart';
import 'package:wavesgoals/screens/history_screen.dart';
import 'package:wavesgoals/screens/home_shell.dart';
import 'package:wavesgoals/screens/profile_screen.dart';
import 'package:wavesgoals/services/emissions.dart';
import 'package:wavesgoals/utils/format.dart';
import 'package:wavesgoals/widgets/score_chart.dart';

DailyRecord record(
  DateTime date,
  double fuelTons,
  double distanceNm, {
  FuelType fuel = FuelType.hfo,
}) => DailyRecord(
  date: date,
  fuel: fuel,
  engine: LngEngine.ottoMedium,
  fuelTons: fuelTons,
  distanceNm: distanceNm,
);

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    UserSession()
      ..clear()
      ..shipType = ShipType.bulkCarrier
      ..fuelType = FuelType.hfo
      ..capacity = 60000;
  });

  test('Yıllık CII toplam yakıt ve mesafeyle hesaplanır', () {
    final session = UserSession()
      ..saveRecord(record(DateTime(2026, 3, 2), 20, 320))
      ..saveRecord(record(DateTime(2026, 3, 1), 30, 280))
      // Limanda geçen gün: yol yok ama yakıtı yıla eklenir.
      ..saveRecord(record(DateTime(2026, 3, 3), 5, 0, fuel: FuelType.mgo))
      ..saveRecord(record(DateTime(2025, 12, 31), 400, 300));

    final summary = session.yearSummary(2026);
    expect(summary.records.map((r) => r.date.day), [1, 2, 3]);
    expect(summary.portDays, 1);
    // 50 · 3,114 + 5 · 3,206 = 171,73 t
    expect(summary.co2, closeTo(171.73, 0.001));
    final cii = session.yearCii(summary)!;
    // 171,73 · 10^6 / (60000 · 600) = 4,7703; gereken 4,5037 → 1,059 → C
    expect(cii.attained, closeTo(4.7703, 0.001));
    expect(cii.grade, CiiGrade.c);
    expect(session.recordCii(summary.records.last), isNull);
  });

  test('Aynı gün ikinci kayıt öncekinin yerine geçer', () {
    final session = UserSession()
      ..saveRecord(record(DateTime(2026, 3, 1, 9), 30, 300))
      ..saveRecord(record(DateTime(2026, 3, 1, 21), 25, 310));
    expect(session.records.single.fuelTons, 25);
  });

  test('Kayıtlar saklanıp geri okunur, bozuk kayıt atlanır', () {
    final session = UserSession()
      ..carbonPrice = 72.5
      ..saveRecord(record(DateTime(2026, 3, 1), 30.5, 300, fuel: FuelType.lng));
    final json =
        jsonDecode(jsonEncode(session.toJson())) as Map<String, dynamic>;
    (json['records'] as List).add({'date': 'bozuk', 'fuel': 'hfo'});
    session
      ..clear()
      ..loadJson(json);
    expect(session.carbonPrice, 72.5);
    final restored = session.records.single;
    expect(restored.date, DateTime(2026, 3, 1));
    expect(restored.fuel, FuelType.lng);
    expect(restored.fuelTons, 30.5);

    // Geçmiş özelliğinden önce açılmış hesaplar da açılır.
    json
      ..remove('records')
      ..remove('carbonPrice');
    session.loadJson(json);
    expect(session.records, isEmpty);
    expect(session.carbonPrice, defaultCarbonPrice);
  });

  test('Önerilen azaltma hedef sınıfa tam ulaştırır', () {
    for (final tons in [26.0, 30.0, 45.0]) {
      CiiResult run(double fuelTons) => calculateCii(
        shipType: ShipType.bulkCarrier,
        capacity: 60000,
        fuel: FuelType.hfo,
        fuelTons: fuelTons,
        distanceNm: 320,
        year: 2027,
      )!;
      final cii = run(tons);
      final needed = tons * cii.reductionFor(CiiGrade.b);
      expect(run(tons - needed - 0.001).grade, CiiGrade.b);
      expect(run(tons - needed + 0.01).grade, CiiGrade.c);
      expect(cii.gradeAt(0.81), run(tons * 0.81).grade);
    }
  });

  testWidgets('Bugün kaydedilir, geçmişte görünür ve güncellenir', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      const MaterialApp(home: HomeShell(imoNumber: '9074729')),
    );
    final save = find.text('Bugünü Kaydet');
    await tester.tap(save);
    await tester.pump();
    expect(UserSession().records, isEmpty); // Değer yokken düğme kapalı

    await tester.enterText(find.byType(TextField).at(0), '0,01');
    await tester.enterText(find.byType(TextField).at(1), '320');
    await tester.pump();
    await tester.tap(save);
    await tester.pump();
    expect(UserSession().records, isEmpty); // Tutarsız veri kaydedilmez

    await tester.enterText(find.byType(TextField).at(0), '30');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Bugün Kaydedildi'), findsOneWidget);
    expect(find.textContaining('1 gün kayıtlı, yıllık sınıf'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), '25');
    await tester.pump();
    await tester.tap(find.text('Bugünün Kaydını Güncelle'));
    await tester.pumpAndSettle();
    expect(UserSession().records.single.fuelTons, 25);

    await tester.tap(find.text('Geçmiş'));
    await tester.pumpAndSettle();
    expect(find.text(formatDate(DateTime.now())), findsOneWidget);
    expect(
      find.textContaining('25,0 ton HFO · 320 deniz mili'),
      findsOneWidget,
    );
    expect(find.byType(ScoreChart), findsNothing); // Tek günle grafik olmaz
  });

  testWidgets('Geçmişte kayıt eklenir, düzenlenir, silinir, geri alınır', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(const MaterialApp(home: HistoryScreen()));
    expect(find.textContaining('Henüz kayıt yok'), findsOneWidget);

    await tester.tap(find.text('Kayıt Ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text("0'dan büyük bir sayı girin"), findsNWidgets(2));

    await tester.enterText(find.byType(TextFormField).at(0), '4');
    await tester.enterText(find.byType(TextFormField).at(1), '2');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.textContaining('uyumlu görünmüyor'), findsOneWidget);

    await tester.tap(find.text('Gemi bütün gün limandaydı'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('4,0 ton HFO · limanda'), findsOneWidget);
    expect(find.textContaining('denizde geçen en az bir gün'), findsOneWidget);

    await tester.tap(find.text('4,0 ton HFO · limanda'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '5');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(UserSession().records.single.fuelTons, 5);

    await tester.tap(find.byTooltip('Kaydı sil'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Henüz kayıt yok'), findsOneWidget);
    await tester.tap(find.text('Geri Al'));
    await tester.pumpAndSettle();
    expect(find.text('5,0 ton HFO · limanda'), findsOneWidget);
  });

  testWidgets('Grafikte dokunulan günün değeri yazar', (tester) async {
    usePhoneScreen(tester);
    final session = UserSession()
      ..saveRecord(record(DateTime(2026, 3, 1), 30, 320))
      ..saveRecord(record(DateTime(2026, 3, 5), 20, 320))
      ..saveRecord(record(DateTime(2026, 3, 6), 4, 0));
    await tester.pumpWidget(const MaterialApp(home: HistoryScreen()));
    final first = session.recordCii(session.records[0])!;
    final last = session.recordCii(session.records[1])!;
    expect(find.text('05.03.2026: ${last.score} puan (A)'), findsOneWidget);

    final chart = find.descendant(
      of: find.byType(ScoreChart),
      matching: find.byType(CustomPaint),
    );
    await tester.tapAt(tester.getTopLeft(chart.first) + const Offset(35, 60));
    await tester.pump();
    expect(find.text('01.03.2026: ${first.score} puan (D)'), findsOneWidget);
  });

  testWidgets('Karbon fiyatı değişince maliyet değişir', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.tap(find.text('85 € / ton'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '5000');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.textContaining('arasında bir fiyat girin'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '100');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('100 € / ton'), findsOneWidget);

    UserSession()
      ..dailyFuelTons = 30
      ..dailyDistanceNm = 320;
    await tester.pumpWidget(
      const MaterialApp(home: DashboardScreen(imoNumber: '9074729')),
    );
    expect(find.text('9.489 €'), findsOneWidget); // 30 · 3,1631 · 100
    expect(find.textContaining('C sınıfı için günlük yakıtı'), findsOneWidget);
    expect(find.textContaining('sınıf D → B olur'), findsOneWidget);
  });
}
