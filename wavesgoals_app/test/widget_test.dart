import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wavesgoals/l10n/app_language.dart';
import 'package:wavesgoals/main.dart';
import 'package:wavesgoals/models/daily_record.dart';
import 'package:wavesgoals/models/user_session.dart';
import 'package:wavesgoals/screens/summary_screen.dart';
import 'package:wavesgoals/screens/login_screen.dart';
import 'package:wavesgoals/services/account_store.dart';
import 'package:wavesgoals/services/emissions.dart';
import 'package:wavesgoals/widgets/language_button.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Splash ekranı uygulama adını gösterir ve girişe geçer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MarineImpactApp());

    expect(find.text('WavesGoals'), findsOneWidget);

    // Splash 3 saniye sonra giriş ekranına yönlendirir.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('Giriş formu boş gönderilince doğrulama hatası verir', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.tap(find.text('Giriş Yap'));
    await tester.pump();

    expect(find.text('IMO numarası gereklidir'), findsOneWidget);
    expect(find.text('Şifre gereklidir'), findsOneWidget);
  });

  test('UserSession tekil (singleton) ve temizlenebilir', () {
    final a = UserSession()..shipName = 'Test Gemisi';
    final b = UserSession();

    expect(identical(a, b), isTrue);
    expect(b.shipName, 'Test Gemisi');

    b.clear();
    expect(a.shipName, isNull);
  });

  testWidgets('Dil düğmesi bütün uygulamayı anında çevirir', (tester) async {
    addTearDown(() => appLanguage.value = AppLanguage.tr);
    await tester.pumpWidget(const MarineImpactApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Giriş Yap'), findsOneWidget);

    await tester.tap(find.byType(LanguageButton));
    await tester.pumpAndSettle();
    expect(find.text('Log In'), findsOneWidget);

    await tester.tap(find.text('Log In'));
    await tester.pump();
    expect(find.text('IMO number is required'), findsOneWidget);

    await tester.tap(find.byType(LanguageButton));
    await tester.pumpAndSettle();
    expect(find.text('Giriş Yap'), findsOneWidget);
  });

  testWidgets('Açık kalan oturum ve dil yeniden açılışta geri gelir', (
    tester,
  ) async {
    addTearDown(() {
      appLanguage.value = AppLanguage.tr;
      UserSession().clear();
    });
    AccountStore.hashIterations = 1;
    await tester.runAsync(() async {
      await AccountStore.restore();
      UserSession()
        ..clear()
        ..imoNumber = '9074729'
        ..shipName = 'Albatros'
        ..shipType = ShipType.tanker
        ..fuelType = FuelType.methanol
        ..capacity = 60000
        ..saveRecord(
          DailyRecord(
            date: DateTime(2026, 5, 1),
            fuel: FuelType.methanol,
            engine: LngEngine.ottoMedium,
            fuelTons: 42.5,
            distanceNm: 320,
          ),
        );
      await AccountStore.register('deneme1');
      appLanguage.value = AppLanguage.en;
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Uygulama kapanıp açılmış gibi: bellek boşalır, kayıt okunur.
      UserSession().clear();
      appLanguage.value = AppLanguage.tr;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('language', 'en');
      await AccountStore.restore();
    });

    await tester.pumpWidget(const MarineImpactApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(SummaryScreen), findsOneWidget);
    expect(find.text('Albatros'), findsOneWidget);
    expect(find.text('42.5 t'), findsOneWidget);
    expect(UserSession().fuelType, FuelType.methanol);
  });
}
