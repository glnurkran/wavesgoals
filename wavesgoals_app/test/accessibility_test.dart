import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wavesgoals/models/daily_record.dart';
import 'package:wavesgoals/models/user_session.dart';
import 'package:wavesgoals/screens/calculator_screen.dart';
import 'package:wavesgoals/screens/certificate_screen.dart';
import 'package:wavesgoals/screens/home_shell.dart';
import 'package:wavesgoals/screens/records_screen.dart';
import 'package:wavesgoals/screens/reports_screen.dart';
import 'package:wavesgoals/screens/insurance_risk_screen.dart';
import 'package:wavesgoals/screens/login_screen.dart';
import 'package:wavesgoals/screens/port_incentives_screen.dart';
import 'package:wavesgoals/screens/profile_screen.dart';
import 'package:wavesgoals/screens/register_screen.dart';
import 'package:wavesgoals/screens/scenario_screen.dart';
import 'package:wavesgoals/screens/scenarios_screen.dart';
import 'package:wavesgoals/screens/ship_details_screen.dart';
import 'package:wavesgoals/services/scenarios.dart';
import 'package:wavesgoals/services/emissions.dart';
import 'package:wavesgoals/theme.dart';

const _screens = <String, Widget>{
  'Giriş': LoginScreen(),
  'Kayıt': RegisterScreen(),
  'Ana ekran': HomeShell(),
  'Kayıtlar': RecordsScreen(),
  'Raporlar': ReportsScreen(),
  'Senaryolar': ScenariosScreen(),
  'Senaryo': ScenarioScreen(scenario: Scenario.fuelSwitch),
  'Sefer analizi': CalculatorScreen(),
  'Limanlar': PortIncentivesScreen(),
  'Güvenlik': InsuranceRiskScreen(),
  'Belge': CertificateScreen(),
  'Profil': ProfileScreen(),
  'Gemi bilgileri': ShipDetailsScreen(),
};

/// Yazı kontrastı, 48 px dokunma alanı ve ekran okuyucu etiketleri.
void main() {
  setUpAll(() async {
    final roboto = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    await roboto.load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final MapEntry(key: name, value: screen) in _screens.entries) {
    testWidgets('$name erişilebilirlik ölçütlerini karşılar', (tester) async {
      final semantics = tester.ensureSemantics();
      // Bütün içerik görünsün diye uzun ekran; ölçüm görünen alanda yapılır.
      tester.view.physicalSize = const Size(390, 2700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      UserSession()
        ..clear()
        ..imoNumber = '9074729'
        ..shipName = 'Albatros'
        ..shipType = ShipType.bulkCarrier
        ..fuelType = FuelType.hfo
        ..capacity = 60000
        ..records = [
          for (final (day, distance) in [(1, 380.0), (2, 410.0), (3, 0.0)])
            DailyRecord(
              date: DateTime(2026, 5, day),
              fuel: FuelType.mgo,
              engine: LngEngine.ottoMedium,
              fuelTons: 24,
              distanceNm: distance,
            ),
        ];
      addTearDown(UserSession().clear);

      await tester.pumpWidget(MaterialApp(theme: appTheme, home: screen));
      await tester.runAsync(
        () => precacheImage(
          const AssetImage('assets/ship_background.jpg'),
          tester.element(find.byType(Scaffold).first),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // Ölçüm düşük çözünürlükte yapılır ve ince harfleri olduğundan soluk
      // görür; renkleri doğru okumak için yazılar büyütülür.
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.view.physicalSize = const Size(780, 5400);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
