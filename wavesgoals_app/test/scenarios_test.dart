import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wavesgoals/models/user_session.dart';
import 'package:wavesgoals/screens/home_shell.dart';
import 'package:wavesgoals/services/emissions.dart';
import 'package:wavesgoals/services/scenarios.dart';

bool solves(Scenario scenario, ScenarioPlan plan) =>
    scenario.evaluate(plan).goals.every((goal) => goal.met);

/// Hedefi tutturan hızlar (%), verilen yakıtla.
List<int> solutions(
  Scenario scenario, {
  FuelType fuel = FuelType.hfo,
  LngEngine engine = LngEngine.ottoMedium,
}) => [
  for (
    var speed = scenario.minSpeedPercent;
    speed <= scenario.maxSpeedPercent;
    speed++
  )
    if (solves(
      scenario,
      ScenarioPlan(speedPercent: speed, fuel: fuel, engine: engine),
    ))
      speed,
];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    UserSession().clear();
  });

  test('Hiçbir senaryo hazır planla çözülmez', () {
    for (final scenario in Scenario.values) {
      expect(solves(scenario, const ScenarioPlan()), isFalse);
    }
  });

  test('Çözümler dar bir aralıktadır ve elle hesapla aynıdır', () {
    // Yıl: 1,150 · (180 + 185·h³) / (180 + 185·h) ≤ 1,06 ve yol ≥ %94
    expect(solutions(Scenario.midYear), [-11, -10, -9]);
    // Sefer: 78.137 € · h² ≤ 55.000 € ve 18,75 / h ≤ 23 gün
    expect(solutions(Scenario.deadline), [-18, -17]);
  });

  test('LNG yalnızca metanı az kaçıran motorla hedefi tutturur', () {
    List<int> lng(LngEngine engine) =>
        solutions(Scenario.fuelSwitch, fuel: FuelType.lng, engine: engine);
    expect(lng(LngEngine.ottoMedium), isEmpty);
    expect(lng(LngEngine.leanBurn), isEmpty);
    expect(lng(LngEngine.ottoSlow), isNotEmpty);
    expect(lng(LngEngine.dieselSlow), contains(0));
    for (final fuel in [FuelType.hfo, FuelType.mgo, FuelType.methanol]) {
      expect(solutions(Scenario.fuelSwitch, fuel: fuel), isEmpty);
    }
  });

  testWidgets('Senaryo denenir, çözülür ve tamamlandı olarak saklanır', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: HomeShell()));
    await tester.tap(find.text('Senaryo'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 3 tamamlandı'), findsOneWidget);
    await tester.tap(find.text('Doğru yakıtı seçin'));
    await tester.pumpAndSettle();
    expect(find.text('Hedefe ulaşılmadı'), findsNothing); // Plan uygulanmadı

    Future<void> choose(String current, String value) async {
      await tester.tap(find.text(current).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(value).last);
      await tester.pumpAndSettle();
    }

    await choose('HFO', 'LNG');
    await tester.tap(find.text('Planı Uygula'));
    await tester.pumpAndSettle();
    expect(find.text('Hedefe ulaşılmadı'), findsOneWidget);
    expect(find.text('%5,7'), findsOneWidget);
    expect(UserSession().solvedScenarios, isEmpty);

    await choose(
      'Otto, orta devirli (%3,1 kaçak)',
      'Dizel, düşük devirli (%0,2 kaçak)',
    );
    await tester.tap(find.text('Planı Uygula'));
    await tester.pumpAndSettle();
    expect(find.text('Hedefe ulaşıldı'), findsOneWidget);
    expect(find.text('Denemeler'), findsOneWidget);

    await tester.tap(find.text('Senaryolara Dön'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3 tamamlandı'), findsOneWidget);
    final saved = UserSession().toJson();
    UserSession()
      ..clear()
      ..loadJson(saved);
    expect(UserSession().solvedScenarios, {'fuelSwitch'});
  });
}
