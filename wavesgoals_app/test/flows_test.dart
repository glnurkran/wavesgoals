import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wavesgoals/l10n/app_language.dart';
import 'package:wavesgoals/models/daily_record.dart';
import 'package:wavesgoals/models/user_session.dart';
import 'package:wavesgoals/screens/calculator_screen.dart';
import 'package:wavesgoals/screens/certificate_screen.dart';
import 'package:wavesgoals/screens/home_shell.dart';
import 'package:wavesgoals/screens/insurance_risk_screen.dart';
import 'package:wavesgoals/screens/login_screen.dart';
import 'package:wavesgoals/screens/port_incentives_screen.dart';
import 'package:wavesgoals/screens/profile_screen.dart';
import 'package:wavesgoals/screens/records_screen.dart';
import 'package:wavesgoals/screens/register_screen.dart';
import 'package:wavesgoals/screens/reports_screen.dart';
import 'package:wavesgoals/screens/ship_details_screen.dart';
import 'package:wavesgoals/screens/summary_screen.dart';
import 'package:wavesgoals/services/account_store.dart';
import 'package:wavesgoals/services/certificate_pdf.dart';
import 'package:wavesgoals/services/demo_data.dart';
import 'package:wavesgoals/services/emission_report_pdf.dart';
import 'package:wavesgoals/services/emissions.dart';
import 'package:wavesgoals/services/risk_report_pdf.dart';
import 'package:wavesgoals/widgets/class_card.dart';
import 'package:wavesgoals/widgets/pdf_button.dart';
import 'package:wavesgoals/widgets/score_chart.dart';

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Şifre özeti ayrı bir isolate'te hesaplandığı için gerçek zaman da geçmeli.
Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(finder, findsWidgets);
}

/// 9074729 / deneme1 hesabını açar ve oturumu kapatır.
Future<void> createAccount(WidgetTester tester) async {
  UserSession()
    ..imoNumber = '9074729'
    ..shipName = 'Martı'
    ..shipType = ShipType.tanker
    ..fuelType = FuelType.hfo
    ..capacity = 60000;
  await tester.runAsync(() async {
    expect(await AccountStore.register('deneme1'), isTrue);
    await AccountStore.logout();
  });
}

DailyRecord dayOf(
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

List<DailyRecord> recordsOf(int year, int days, double fuelTons) => [
  for (var day = 1; day <= days; day++)
    dayOf(DateTime(year, 3, day), fuelTons, 320),
];

void useBulkCarrier() => UserSession()
  ..shipType = ShipType.bulkCarrier
  ..fuelType = FuelType.hfo
  ..capacity = 60000;

void main() {
  // Varsayılan test yazı tipi harfleri olduğundan geniş çizer ve sahte
  // taşma hataları üretir.
  setUpAll(() async {
    final roboto = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    await roboto.load();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AccountStore.hashIterations = 1;
    UserSession().clear();
  });

  testWidgets('Yanlış şifre reddedilir, doğru şifre kayıtlı gemiyi getirir', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await createAccount(tester);
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.enterText(find.byType(TextFormField).at(0), '9074729');
    await tester.enterText(find.byType(TextFormField).at(1), 'yanlis1');
    await tester.tap(find.text('Giriş Yap'));
    await pumpUntil(tester, find.textContaining('şifre hatalı'));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(UserSession().imoNumber, isNull);

    await tester.enterText(find.byType(TextFormField).at(1), 'deneme1');
    await tester.tap(find.text('Giriş Yap'));
    await pumpUntil(tester, find.byType(HomeShell));
    await tester.pumpAndSettle();
    expect(find.text('Martı'), findsOneWidget);

    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('IMO: 9074729'), findsOneWidget);
    await tester.ensureVisible(find.text('Oturumu Kapat'));
    await tester.tap(find.text('Oturumu Kapat'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);
    expect(UserSession().imoNumber, isNull);

    // Çıkış hesabı silmez.
    final success = await tester.runAsync(
      () => AccountStore.login('9074729', 'deneme1'),
    );
    expect(success, isTrue);
    expect(UserSession().shipName, 'Martı');
  });

  testWidgets('Aynı IMO ile ikinci hesap açılamaz', (tester) async {
    await createAccount(tester);
    UserSession()
      ..imoNumber = '9074729'
      ..shipName = 'Başka Gemi';
    expect(
      await tester.runAsync(() => AccountStore.register('farkli1')),
      isFalse,
    );
    expect(
      await tester.runAsync(() => AccountStore.login('9074729', 'deneme1')),
      isTrue,
    );
    expect(UserSession().shipName, 'Martı');
  });

  testWidgets('Hesabı Sil onay ister ve hesabı cihazdan kaldırır', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await createAccount(tester);
    await tester.runAsync(() => AccountStore.login('9074729', 'deneme1'));
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.ensureVisible(find.text('Hesabı Sil'));
    await tester.tap(find.text('Hesabı Sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(await AccountStore.exists('9074729'), isTrue);

    await tester.tap(find.text('Hesabı Sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesabı Sil').last);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(await AccountStore.exists('9074729'), isFalse);
  });

  testWidgets('Şifremi unuttum yalnızca onayla hesabı siler', (tester) async {
    usePhoneScreen(tester);
    await createAccount(tester);
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.tap(find.text('Şifremi unuttum'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Önce bu cihazda'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), '9074729');
    await tester.tap(find.text('Şifremi unuttum'));
    await tester.pumpAndSettle();
    expect(await AccountStore.exists('9074729'), isTrue);
    await tester.tap(find.text('Hesabı Sil'));
    await tester.pumpAndSettle();
    expect(await AccountStore.exists('9074729'), isFalse);
  });

  testWidgets('Kayıt geçersiz IMO ve e-postayı reddeder', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'abcde');
    await tester.enterText(fields.at(2), '@');
    await tester.ensureVisible(find.text('Kayıt Ol'));
    await tester.tap(find.text('Kayıt Ol'));
    await tester.pump();
    expect(find.text('IMO numarası 7 rakamdan oluşmalıdır'), findsOneWidget);
    expect(find.text('Geçerli bir e-posta girin'), findsOneWidget);
    expect(find.text('Lütfen yakıt türünü seçin'), findsOneWidget);
  });

  testWidgets('Kayıt gemi bilgilerini oturuma yazar', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    Future<void> choose(String label, String value) async {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label), warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(find.text(value).last);
      await tester.pumpAndSettle();
    }

    await choose('Gemi Türü', 'Römorkör');
    expect(find.text('Taşıma Kapasitesi (DWT)'), findsNothing);
    await choose('Gemi Türü', 'Tanker');
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(2), '45000');
    await choose('Gemi Türü', 'Kruvaziyer');
    expect(find.text('45000'), findsNothing);
    await choose('Gemi Türü', 'Tanker');
    await choose('Yakıt Türü', 'LNG');
    await tester.enterText(fields.at(0), '9074729');
    await tester.enterText(fields.at(1), 'Karadeniz Yıldızı');
    await tester.enterText(fields.at(2), '60.000');
    await tester.enterText(fields.at(3), 'kaptan@ornek.com');
    await tester.enterText(fields.at(4), 'deneme1');
    await tester.ensureVisible(find.text('Kayıt Ol'));
    await tester.tap(find.text('Kayıt Ol'));
    await pumpUntil(tester, find.byType(HomeShell));
    expect(UserSession().shipType, ShipType.tanker);
    expect(UserSession().fuelType, FuelType.lng);
    expect(UserSession().capacity, 60000);
  });

  testWidgets('Girilen gün özette, analizde ve kayıtlarda aynı sonucu verir', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useBulkCarrier();
    await tester.pumpWidget(const MaterialApp(home: HomeShell()));
    await tester.tap(find.text('İlk Veriyi Gir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '30');
    await tester.enterText(find.byType(TextFormField).at(1), '320');
    await tester.pump();
    final cii = calculateCii(
      shipType: ShipType.bulkCarrier,
      capacity: 60000,
      fuel: FuelType.hfo,
      fuelTons: 30,
      distanceNm: 320,
      year: DateTime.now().year,
    )!;
    final result = '${cii.score} puan (${cii.grade.label})';
    expect(find.text('93,4 ton CO₂ · $result'), findsOneWidget); // Ön izleme
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(
      find.text('${cii.grade.description} · ${cii.score} puan'),
      findsOneWidget,
    );
    expect(find.text('93,4 ton'), findsOneWidget);
    expect(find.text('8.066 €'), findsOneWidget);
    expect(find.text('Bugünü Düzenle'), findsOneWidget);
    expect(
      find.textContaining('5,7 ton yakıt ve 1.533 € tasarruf'),
      findsOneWidget,
    );

    await tester.tap(find.text('Kayıtlar'));
    await tester.pumpAndSettle();
    expect(
      find.text('30,0 ton HFO · 320 deniz mili · $result'),
      findsOneWidget,
    );

    await tester.tap(find.text('Analiz'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        result.replaceFirst(result, '${cii.grade.label} (${cii.score} puan)'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Standart hız'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ekonomik (%10 yavaş)').last);
    await tester.pumpAndSettle();
    expect(find.text('24,3 ton'), findsOneWidget);
    expect(find.text('-5,7 ton'), findsOneWidget);
    expect(find.text('-1.533 €'), findsOneWidget);
    expect(find.text('+%11'), findsOneWidget);
  });

  testWidgets('Hesap adımları özette kapalı gelir, açılınca görünür', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useBulkCarrier();
    UserSession().saveRecord(dayOf(DateTime(2026, 5, 1), 30, 320));
    await tester.pumpWidget(const MaterialApp(home: SummaryScreen()));
    const step = '30,00 ton HFO × 3,114 = 93,42 ton';
    expect(find.text(step), findsNothing);
    await tester.tap(find.text('Nasıl hesaplandı?'));
    await tester.pumpAndSettle();
    expect(find.text(step), findsOneWidget);
    expect(
      find.text('A ≤ 0,86 · B ≤ 0,94 · C ≤ 1,06 · D ≤ 1,18'),
      findsOneWidget,
    );
  });

  testWidgets('Gemi bilgisi olmayan kullanıcı özetten ekleyebilir', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(const MaterialApp(home: HomeShell()));
    expect(find.textContaining('Gemi bilgileri girilmemiş'), findsOneWidget);
    await tester.tap(find.text('Gemi Bilgilerini Gir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Martı');
    for (final (label, value) in [
      ('Gemi Türü', 'Römorkör'),
      ('Yakıt Türü', 'MGO / MDO'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(value).last);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Martı'), findsOneWidget);

    UserSession().saveRecord(dayOf(DateTime.now(), 10, 50, fuel: FuelType.mgo));
    await tester.pumpWidget(MaterialApp(home: SummaryScreen(key: UniqueKey())));
    expect(
      find.textContaining('CII bu gemi türüne uygulanmaz'),
      findsOneWidget,
    );
    expect(find.text('Kapsam dışı'), findsOneWidget);
    expect(find.text('32,1 ton'), findsOneWidget);
  });

  testWidgets('Liman ekranı yakıta uyan Singapur indirimini söyler', (
    tester,
  ) async {
    usePhoneScreen(tester);
    for (final (fuel, engine, text) in [
      (FuelType.hfo, LngEngine.ottoMedium, 'indirim yok'),
      (FuelType.methanol, LngEngine.ottoMedium, 'Metanol: %30'),
      (FuelType.lng, LngEngine.ottoMedium, 'LNG: %20'),
      (FuelType.lng, LngEngine.dieselSlow, 'LNG: %30'),
    ]) {
      UserSession()
        ..fuelType = fuel
        ..lngEngine = engine;
      await tester.pumpWidget(
        MaterialApp(home: PortIncentivesScreen(key: UniqueKey())),
      );
      expect(find.textContaining(text), findsOneWidget, reason: text);
    }
    expect(find.text('Resmi sayfa'), findsNWidgets(2));
  });

  testWidgets('Mantıksız değerler kaydedilmez', (tester) async {
    usePhoneScreen(tester);
    useBulkCarrier();
    await tester.pumpWidget(const MaterialApp(home: HomeShell()));
    await tester.tap(find.text('İlk Veriyi Gir'));
    await tester.pumpAndSettle();
    for (final (fuel, distance, message) in [
      ('0,01', '320', 'uyumlu görünmüyor'),
      ('30', '5', 'uyumlu görünmüyor'),
      ('30', '5000', 'en fazla 1.000 olabilir'),
      ('3000', '320', 'en fazla 500 olabilir'),
      ('-50', '320', "0'dan büyük"),
      ('abc', '320', "0'dan büyük"),
    ]) {
      await tester.enterText(find.byType(TextFormField).at(0), fuel);
      await tester.enterText(find.byType(TextFormField).at(1), distance);
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.textContaining(message), findsOneWidget, reason: message);
      expect(UserSession().records, isEmpty);
    }

    await tester.pumpWidget(
      MaterialApp(
        home: CalculatorScreen(
          draft: VoyageDraft()
            ..edited = true
            ..fuelTons = 1
            ..distanceNm = 9000,
        ),
      ),
    );
    expect(find.textContaining('uyumlu görünmüyor'), findsOneWidget);
    expect(find.textContaining('puan)'), findsNothing);
  });

  testWidgets('Hesaplama esasları seçili yakıtı ve kapsamı yazar', (
    tester,
  ) async {
    usePhoneScreen(tester);
    useBulkCarrier();
    final draft = VoyageDraft()
      ..edited = true
      ..scope = VoyageScope.toOrFromEu
      ..distanceNm = 310
      ..fuelTons = 25415;
    await tester.pumpWidget(MaterialApp(home: CalculatorScreen(draft: draft)));
    // Tutarsız veride yalnızca uyarı vardır, sonuç yoktur.
    expect(find.textContaining('uyumlu görünmüyor'), findsOneWidget);
    expect(find.text('Sefer sonuçları'), findsNothing);

    await tester.enterText(find.byType(TextField).at(1), '23');
    await tester.pump();
    expect(find.text('Sefer sonuçları'), findsOneWidget);
    expect(find.text('3.092 €'), findsOneWidget); // 23 · 3,1631 · %50 · 85
    await tester.ensureVisible(find.text('Hesaplama esasları'));
    await tester.tap(find.text('Hesaplama esasları'));
    await tester.pumpAndSettle();
    expect(find.text('1 ton HFO = 3,114 ton CO₂'), findsOneWidget);
    expect(find.textContaining('AB ile AB dışı arası: %50; '), findsOneWidget);
    expect(find.text('Resmi kural'), findsNWidgets(3));
    expect(find.text('Kabul'), findsNWidgets(3));
  });

  testWidgets('Küçük feribota EU ETS maliyeti yazılmaz', (tester) async {
    usePhoneScreen(tester);
    UserSession()
      ..shipType = ShipType.roRoPassenger
      ..fuelType = FuelType.mgo
      ..capacity = 3000
      ..saveRecord(dayOf(DateTime.now(), 10, 200, fuel: FuelType.mgo));
    await tester.pumpWidget(const MaterialApp(home: SummaryScreen()));
    expect(find.text('Kapsam dışı'), findsOneWidget);
    expect(
      find.text('CII 5.000 GT altındaki gemilere uygulanmaz.'),
      findsOneWidget,
    );
  });

  testWidgets('LNG seçilince motor türü sorulur ve kaydedilir', (tester) async {
    usePhoneScreen(tester);
    UserSession()
      ..shipName = 'Martı'
      ..shipType = ShipType.tanker
      ..fuelType = FuelType.lng
      ..capacity = 60000;
    await tester.pumpWidget(const MaterialApp(home: ShipDetailsScreen()));
    await tester.tap(find.text('Otto, orta devirli'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dizel, düşük devirli').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), '5');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('100 ile 600.000 DWT arasında olmalı'), findsOneWidget);
    expect(UserSession().lngEngine, LngEngine.ottoMedium);

    await tester.enterText(find.byType(TextFormField).at(1), '60.000');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(UserSession().lngEngine, LngEngine.dieselSlow);
    final saved = UserSession().toJson();
    UserSession()
      ..clear()
      ..loadJson(saved);
    expect(UserSession().lngEngine, LngEngine.dieselSlow);
  });

  testWidgets('Güvenlik skoru yalnızca işaretlenen maddelerden oluşur', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(const MaterialApp(home: InsuranceRiskScreen()));
    expect(find.text('%0'), findsOneWidget);
    await tester.tap(find.text('Eğitim kayıtları güncel'));
    await tester.pump();
    expect(find.text('%11'), findsOneWidget);
    await tester.tap(find.text('Eğitim kayıtları güncel'));
    await tester.pump();
    expect(find.text('%0'), findsOneWidget);
    final all = riskChecklist.values.expand((items) => items).toSet();
    expect(riskScore(all), 100);
  });

  testWidgets('Ekranlarda karşılığı olmayan iddia yok', (tester) async {
    usePhoneScreen(tester);
    final claims = RegExp(
      r'şifrelen|E2EE|SSL|MSC\.428|Cyber|yapay zeka|\bAI\b|COMPLIANCE|iletildi',
      caseSensitive: false,
    );
    for (final screen in const [
      SummaryScreen(),
      ReportsScreen(),
      CalculatorScreen(),
      InsuranceRiskScreen(),
      ProfileScreen(),
    ]) {
      await tester.pumpWidget(MaterialApp(home: screen));
      expect(find.textContaining(claims), findsNothing, reason: '$screen');
    }
  });

  testWidgets('Belge 30 günlük kayıt ve C sınıfı ister', (tester) async {
    usePhoneScreen(tester);
    for (final (days, fuel, allowed, message) in [
      (0, 25.0, false, '0 / 30 gün'),
      (29, 25.0, false, '29 / 30 gün'),
      (30, 32.0, false, 'C veya üzeri olmalıdır'),
      (30, 25.0, true, '01.03.2026 – 30.03.2026'),
    ]) {
      UserSession()
        ..imoNumber = '9074729'
        ..shipType = ShipType.bulkCarrier
        ..fuelType = FuelType.hfo
        ..capacity = 60000
        ..records = recordsOf(2026, days, fuel);
      await tester.pumpWidget(
        MaterialApp(home: CertificateScreen(key: UniqueKey())),
      );
      expect(find.textContaining(message), findsOneWidget, reason: message);
      expect(find.text('60.000 DWT'), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('PDF BELGESİNİ İNDİR'),
          matching: find.bySubtype<FilledButton>(),
        ),
      );
      expect(button.onPressed != null, allowed, reason: message);
    }

    // Yeni yılın birkaç günü varken yeterli kaydı olan yıl açılır.
    UserSession().records.addAll(recordsOf(2027, 2, 40));
    await tester.pumpWidget(
      MaterialApp(home: CertificateScreen(key: UniqueKey())),
    );
    expect(find.text('Gereken CII (2026)'), findsOneWidget);
    await tester.tap(find.text('2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2027').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('2 / 30 gün'), findsOneWidget);
  });

  testWidgets('Analizde yazılanlar sekme değişince kalır', (tester) async {
    usePhoneScreen(tester);
    useBulkCarrier();
    UserSession().saveRecord(dayOf(DateTime(2026, 5, 1), 30, 320));
    await tester.pumpWidget(const MaterialApp(home: HomeShell()));
    Future<void> tab(String name) async {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }

    await tab('Analiz');
    expect(find.text('Son kaydın değerlerine dön'), findsNothing);
    await tester.enterText(find.byType(TextField).at(0), '1500');
    await tester.enterText(find.byType(TextField).at(1), '140');
    await tester.tap(find.text('Standart hız'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ekonomik (%10 yavaş)').last);
    await tester.pumpAndSettle();

    await tab('Raporlar');
    await tab('Analiz');
    expect(find.text('1500'), findsOneWidget);
    expect(find.text('140'), findsOneWidget);
    expect(find.text('Ekonomik (%10 yavaş)'), findsOneWidget);

    await tester.tap(find.text('Son kaydın değerlerine dön'));
    await tester.pumpAndSettle();
    expect(find.text('320'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
    expect(find.text('Son kaydın değerlerine dön'), findsNothing);
  });

  testWidgets('Örnek gemi yılın hangi günü açılırsa açılsın belge alır', (
    tester,
  ) async {
    for (var day = 0; day < 365; day++) {
      final now = DateTime(2027, 1, 1 + day);
      loadDemoSession(now: now);
      final session = UserSession();
      expect(
        canIssueCertificate(session.yearSummary(session.mainYear)),
        isTrue,
        reason: '$now',
      );
    }
  });

  testWidgets('PDF Türkçe karakterlerle üretilir', (tester) async {
    UserSession()
      ..imoNumber = '9074729'
      ..shipName = 'Karadeniz Yıldızı ŞĞİÜÖÇ şğıüöç'
      ..shipType = ShipType.bulkCarrier
      ..capacity = 60000
      ..records = recordsOf(2026, 30, 25);
    final summary = UserSession().yearSummary(2026);
    final cii = UserSession().yearCii(summary)!;
    final bytes = await tester.runAsync(
      () => buildCertificatePdf(
        rows: certificateRows(summary, cii, DateTime(2027, 1, 5)),
        cii: cii,
      ),
    );
    expect(String.fromCharCodes(bytes!.take(4)), '%PDF');
    final sample = Platform.environment['PDF_SAMPLE'];
    if (sample != null) File(sample).writeAsBytesSync(bytes);
  });

  testWidgets('Güvenlik raporu PDF olarak üretilir', (tester) async {
    final bytes = await tester.runAsync(
      () => buildRiskReportPdf(
        shipName: 'Karadeniz Yıldızı',
        imoNumber: '9074729',
        checked: {riskChecklist.values.first.first},
        date: DateTime(2027, 1, 5),
      ),
    );
    expect(String.fromCharCodes(bytes!.take(4)), '%PDF');
  });

  Future<void> openShipDetails(WidgetTester tester) async {
    usePhoneScreen(tester);
    UserSession()
      ..shipName = 'Martı'
      ..shipType = ShipType.tanker
      ..fuelType = FuelType.hfo
      ..capacity = 60000;
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.ensureVisible(find.text('Gemi Bilgilerini Düzenle'));
    await tester.tap(find.text('Gemi Bilgilerini Düzenle'));
    await tester.pumpAndSettle();
  }

  testWidgets('Kaydedilmemiş değişiklik çıkmadan önce sorulur', (tester) async {
    await openShipDetails(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Albatros');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Değişiklikler kaydedilmedi'), findsOneWidget);

    await tester.tap(find.text('Düzenlemeye Dön'));
    await tester.pumpAndSettle();
    expect(find.byType(ShipDetailsScreen), findsOneWidget);
    expect(find.text('Albatros'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydetmeden Çık'));
    await tester.pumpAndSettle();
    expect(find.byType(ShipDetailsScreen), findsNothing);
    expect(UserSession().shipName, 'Martı');
  });

  testWidgets('Değişiklik yoksa sormadan çıkar, kaydedince bildirir', (
    tester,
  ) async {
    await openShipDetails(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.byType(ShipDetailsScreen), findsNothing);

    await tester.tap(find.text('Gemi Bilgilerini Düzenle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Albatros');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Gemi bilgileri kaydedildi.'), findsOneWidget);
    expect(UserSession().shipName, 'Albatros');
  });

  testWidgets('Bitti tuşu girişi gönderir, hata düzeltince kaybolur', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.showKeyboard(find.byType(TextFormField).last);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('IMO numarası gereklidir'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '9074729');
    await tester.pumpAndSettle();
    expect(find.text('IMO numarası gereklidir'), findsNothing);
  });

  testWidgets('Şifre gösterilip gizlenebilir', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    bool hidden() =>
        tester.widget<EditableText>(find.byType(EditableText).last).obscureText;
    expect(hidden(), isTrue);
    await tester.tap(find.byTooltip('Şifreyi göster'));
    await tester.pump();
    expect(hidden(), isFalse);
    await tester.tap(find.byTooltip('Şifreyi gizle'));
    await tester.pump();
    expect(hidden(), isTrue);
  });

  testWidgets('PDF hazırlanırken bekletir, olmazsa söyler', (tester) async {
    final pdf = Completer<Uint8List>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PdfButton(
            label: 'İndir',
            filename: 'a.pdf',
            buildPdf: () => pdf.future,
          ),
        ),
      ),
    );
    await tester.tap(find.text('İndir'));
    await tester.pump();
    expect(find.text('PDF hazırlanıyor…'), findsOneWidget);

    pdf.completeError(StateError('bozuk'));
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isStateError);
    expect(find.textContaining('PDF oluşturulamadı'), findsOneWidget);
    expect(find.text('İndir'), findsOneWidget);
  });

  testWidgets('Örnek veriyle gezilir, hiçbir şey kaydedilmez', (tester) async {
    usePhoneScreen(tester);
    // Aynı IMO ile gerçek hesap varsa örnek onun verisini değiştirmemeli.
    await createAccount(tester);
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.tap(find.text('Örnek veriyle dene'));
    await tester.pumpAndSettle();
    expect(find.text('Örnek Gemi'), findsOneWidget);
    expect(find.byType(ClassCard), findsOneWidget);
    expect(find.byType(ScoreChart), findsOneWidget);
    await tester.tap(find.text('Bugünün Verisini Gir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '28');
    await tester.enterText(find.byType(TextFormField).at(1), '320');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Hesabı Sil'), findsNothing);
    expect(find.text('Örnekten Çık'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesap Aç'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(UserSession().shipType, isNull);

    await tester.runAsync(() => AccountStore.login('9074729', 'deneme1'));
    expect(UserSession().shipName, 'Martı');
    expect(UserSession().records, isEmpty);
  });

  testWidgets('Geri tuşu önce özete döner; geniş ekranda menü soldadır', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(const MaterialApp(home: HomeShell()));
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.text('Kayıtlar'));
    await tester.pumpAndSettle();
    expect(find.byType(RecordsScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SummaryScreen), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('Raporlar sekmesi bütün PDF yollarını gösterir', (tester) async {
    usePhoneScreen(tester);
    useBulkCarrier();
    await tester.pumpWidget(const MaterialApp(home: HomeShell()));
    await tester.tap(find.text('Raporlar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kayıt bulunmuyor'), findsNWidgets(2));
    expect(find.text('0 / 30 gün tamamlandı'), findsOneWidget);

    UserSession().records = recordsOf(2026, 12, 25);
    await tester.pumpWidget(MaterialApp(home: ReportsScreen(key: UniqueKey())));
    for (final label in ['Günlük Raporu İndir', 'Yıllık Raporu İndir']) {
      final button = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text(label),
          matching: find.bySubtype<FilledButton>(),
        ),
      );
      expect(button.onPressed, isNotNull); // İlk günden itibaren açık
    }
    expect(find.text('12 / 30 gün tamamlandı'), findsOneWidget);
    await tester.ensureVisible(find.text('Listeyi Aç'));
    await tester.tap(find.text('Listeyi Aç'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Eğitim kayıtları güncel'));
    await tester.tap(find.text('Eğitim kayıtları güncel'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 / 9 madde işaretli'), findsOneWidget);

    UserSession().records = recordsOf(2026, 30, 25);
    await tester.pumpWidget(MaterialApp(home: ReportsScreen(key: UniqueKey())));
    expect(find.text('Hazır: 2026, sınıf B'), findsOneWidget);
  });

  testWidgets('Günlük ve yıllık rapor PDF olarak üretilir', (tester) async {
    addTearDown(() => appLanguage.value = AppLanguage.tr);
    for (final language in AppLanguage.values) {
      appLanguage.value = language;
      loadDemoSession(now: DateTime(2027, 1, 20));
      final session = UserSession()..shipName = 'Karadeniz Yıldızı';
      final inPort = session.records.firstWhere((record) => record.inPort);
      final sea = session.lastSeaRecord!;
      for (final (name, build) in [
        ('gunluk', () => buildDailyReportPdf(sea)),
        ('liman', () => buildDailyReportPdf(inPort)),
        ('yillik', () => buildAnnualReportPdf(session.yearSummary(2026))),
        ('tekgun', () => buildAnnualReportPdf(YearSummary(2026, [sea]))),
      ]) {
        final bytes = await tester.runAsync(build);
        expect(String.fromCharCodes(bytes!.take(4)), '%PDF', reason: name);
        final folder = Platform.environment['PDF_FOLDER'];
        if (folder != null) {
          File('$folder/${name}_${language.name}.pdf').writeAsBytesSync(bytes);
        }
      }
    }
  });

  testWidgets('Gemi adındaki sıra dışı karakterler PDF üretimini bozmaz', (
    tester,
  ) async {
    useBulkCarrier();
    UserSession()
      ..shipName = 'Şğ 🚢🌊 −-–— ·∙• ΩΩ ﬁ ≤≥ ÷ \u00a0 漢字 é'
      ..records = recordsOf(2026, 30, 25);
    final session = UserSession();
    final summary = session.yearSummary(2026);
    final cii = session.yearCii(summary)!;
    for (final build in [
      () => buildDailyReportPdf(session.records.first),
      () => buildAnnualReportPdf(summary),
      () => buildCertificatePdf(
        rows: certificateRows(summary, cii, DateTime(2027, 1, 5)),
        cii: cii,
      ),
      () => buildRiskReportPdf(
        shipName: session.shipName!,
        imoNumber: '9074729',
        checked: {},
        date: DateTime(2027, 1, 5),
      ),
    ]) {
      final bytes = await tester.runAsync(build);
      expect(String.fromCharCodes(bytes!.take(4)), '%PDF');
    }
    expect(pdfText('Şğ 🚢'), 'Şğ ?');
  });
}
