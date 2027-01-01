import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wavesgoals/l10n/app_language.dart';
import 'package:wavesgoals/models/daily_record.dart';
import 'package:wavesgoals/models/user_session.dart';
import 'package:wavesgoals/screens/calculator_screen.dart';
import 'package:wavesgoals/screens/certificate_screen.dart';
import 'package:wavesgoals/screens/dashboard_screen.dart';
import 'package:wavesgoals/screens/history_screen.dart';
import 'package:wavesgoals/screens/home_shell.dart';
import 'package:wavesgoals/screens/insurance_risk_screen.dart';
import 'package:wavesgoals/screens/login_screen.dart';
import 'package:wavesgoals/screens/onboarding_screen.dart';
import 'package:wavesgoals/screens/port_incentives_screen.dart';
import 'package:wavesgoals/screens/profile_screen.dart';
import 'package:wavesgoals/screens/register_screen.dart';
import 'package:wavesgoals/screens/ship_details_screen.dart';
import 'package:wavesgoals/services/emissions.dart';
import 'package:wavesgoals/theme.dart';
import 'package:wavesgoals/widgets/language_button.dart';

const _screens = <String, Widget>{
  'Giriş': LoginScreen(),
  'Kayıt': RegisterScreen(),
  'Kişiselleştirme': OnboardingScreen(imoNumber: '9074729'),
  'Ana ekran': HomeShell(imoNumber: '9074729'),
  'Geçmiş': HistoryScreen(),
  'Sefer analizi': CalculatorScreen(fuelTons: 2500, distanceNm: 12000),
  'Limanlar': PortIncentivesScreen(),
  'Güvenlik': InsuranceRiskScreen(),
  'Belge': CertificateScreen(),
  'Profil': ProfileScreen(),
  'Gemi bilgileri': ShipDetailsScreen(),
};

/// Taşan her satır veya sütun Flutter'da hata üretir ve testi düşürür.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  setUpAll(() async {
    final roboto = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    await roboto.load();
  });

  for (final language in AppLanguage.values) {
    for (final (size, textScale) in const [
      (Size(320, 568), 1.0),
      (Size(360, 740), 1.5),
      (Size(740, 360), 1.0),
      (Size(1280, 800), 1.0),
    ]) {
      for (final MapEntry(key: name, value: screen) in _screens.entries) {
        testWidgets(
          '$name ${size.width.toInt()}x${size.height.toInt()} yazı x$textScale ${language.name}',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            tester.platformDispatcher.textScaleFactorTestValue = textScale;
            addTearDown(tester.view.reset);
            addTearDown(tester.platformDispatcher.clearAllTestValues);
            appLanguage.value = language;
            addTearDown(() => appLanguage.value = AppLanguage.tr);
            UserSession()
              ..clear()
              ..imoNumber = '9074729'
              ..shipName = 'Mavi Deniz'
              ..shipType = ShipType.roRoPassenger
              ..fuelType = FuelType.mgo
              ..capacity = 160000
              ..dailyFuelTons = 100
              ..dailyDistanceNm = 400
              ..level = DetailLevel.detailed
              ..records = [
                for (final (day, distance) in [
                  (1, 380.0),
                  (2, 410.0),
                  (3, 0.0),
                ])
                  DailyRecord(
                    date: DateTime(2026, 5, day),
                    fuel: FuelType.mgo,
                    engine: LngEngine.ottoMedium,
                    fuelTons: 24,
                    distanceNm: distance,
                  ),
              ];

            await tester.pumpWidget(MaterialApp(theme: appTheme, home: screen));
            if (screen is HomeShell) {
              await tester.enterText(find.byType(TextField).at(0), '250,5');
              await tester.enterText(find.byType(TextField).at(1), '320');
            }
            await tester.pumpAndSettle();
            if (language == AppLanguage.en) _expectNoTurkish();
          },
        );
      }
    }
  }

  testWidgets('Yazılı sayı dil değişince değerini korur', (tester) async {
    addTearDown(() => appLanguage.value = AppLanguage.tr);
    UserSession()
      ..clear()
      ..shipType = ShipType.bulkCarrier
      ..fuelType = FuelType.hfo
      ..capacity = 60000;
    await tester.pumpWidget(
      LanguageScope(
        child: const MaterialApp(home: DashboardScreen(imoNumber: '9074729')),
      ),
    );
    await tester.enterText(find.byType(TextField).at(0), '400,5');
    await tester.enterText(find.byType(TextField).at(1), '1.000');
    await tester.pump();
    expect(find.text('1.247,2 ton'), findsOneWidget);

    await tester.tap(find.byType(LanguageButton));
    await tester.pumpAndSettle();
    expect(find.text('400.5'), findsOneWidget);
    expect(find.text('1000'), findsOneWidget);
    expect(find.text('1,247.2 t'), findsOneWidget);

    await tester.tap(find.byType(LanguageButton));
    await tester.pumpAndSettle();
    expect(find.text('400,5'), findsOneWidget);
    expect(find.text('1.247,2 ton'), findsOneWidget);
  });
}

/// İngilizce ekranda Türkçe harf içeren metin kalmamalı (yer adları hariç).
void _expectNoTurkish() {
  final turkish = RegExp('[çğışöüÇĞİŞÖÜ]');
  final texts = find
      .byType(RichText)
      .evaluate()
      .map((element) => (element.widget as RichText).text.toPlainText())
      .where((text) => turkish.hasMatch(text) && !text.contains('Ambarlı'));
  expect(texts, isEmpty);
}
