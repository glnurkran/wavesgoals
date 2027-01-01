import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wavesgoals/models/user_session.dart';
import 'package:wavesgoals/screens/calculator_screen.dart';
import 'package:wavesgoals/screens/certificate_screen.dart';
import 'package:wavesgoals/screens/dashboard_screen.dart';
import 'package:wavesgoals/screens/history_screen.dart';
import 'package:wavesgoals/screens/home_shell.dart';
import 'package:wavesgoals/screens/insurance_risk_screen.dart';
import 'package:wavesgoals/screens/login_screen.dart';
import 'package:wavesgoals/screens/port_incentives_screen.dart';
import 'package:wavesgoals/screens/profile_screen.dart';
import 'package:wavesgoals/screens/register_screen.dart';
import 'package:wavesgoals/screens/ship_details_screen.dart';
import 'package:wavesgoals/services/account_store.dart';
import 'package:wavesgoals/services/certificate_pdf.dart';
import 'package:wavesgoals/services/emissions.dart';
import 'package:wavesgoals/services/risk_report_pdf.dart';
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
    await pumpUntil(tester, find.byType(DashboardScreen));
    await tester.pumpAndSettle();
    expect(find.text('Martı'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), '30');
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('IMO: 9074729'), findsOneWidget);
    await tester.ensureVisible(find.text('Oturumu Kapat'));
    await tester.tap(find.text('Oturumu Kapat'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(DashboardScreen), findsNothing);
    expect(UserSession().imoNumber, isNull);

    // Çıkış hesabı silmez; girilen yakıt da hatırlanır.
    final success = await tester.runAsync(
      () => AccountStore.login('9074729', 'deneme1'),
    );
    expect(success, isTrue);
    expect(UserSession().dailyFuelTons, 30);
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
    await pumpUntil(tester, find.text('Başlayalım'));
    expect(UserSession().shipType, ShipType.tanker);
    expect(UserSession().fuelType, FuelType.lng);
    expect(UserSession().capacity, 60000);
  });

  testWidgets('Aynı girdiler Dashboard ve Analitikte aynı sonucu verir', (
    tester,
  ) async {
    usePhoneScreen(tester);
    UserSession()
      ..shipType = ShipType.bulkCarrier
      ..fuelType = FuelType.hfo
      ..capacity = 60000;
    await tester.pumpWidget(
      const MaterialApp(home: HomeShell(imoNumber: '9074729')),
    );
    await tester.enterText(find.byType(TextField).at(0), '30');
    await tester.enterText(find.byType(TextField).at(1), '320');
    await tester.pump();
    final cii = calculateCii(
      shipType: ShipType.bulkCarrier,
      capacity: 60000,
      fuel: FuelType.hfo,
      fuelTons: 30,
      distanceNm: 320,
      year: DateTime.now().year,
    )!;
    expect(find.text('${cii.score}'), findsOneWidget);
    expect(find.text('93,4 ton'), findsOneWidget);
    expect(find.text('8.066 €'), findsOneWidget);

    await tester.tap(find.text('Analiz'));
    await tester.pumpAndSettle();
    expect(find.text('${cii.grade.label} (${cii.score} puan)'), findsOneWidget);
    expect(find.text('93,4 ton'), findsOneWidget);

    await tester.ensureVisible(find.text('Standart hız'));
    await tester.tap(find.text('Standart hız'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ekonomik (%10 yavaş)').last);
    await tester.pumpAndSettle();
    expect(find.text('24,3 ton'), findsOneWidget);
    expect(find.text('-5,7 ton'), findsOneWidget);
    expect(find.text('-1.533 €'), findsOneWidget);
    expect(find.text('+%11'), findsOneWidget);
  });

  testWidgets('Bilgi düzeyi ana ekranda gösterilenleri değiştirir', (
    tester,
  ) async {
    usePhoneScreen(tester);
    for (final (level, scale, steps) in [
      (DetailLevel.simple, findsNothing, findsNothing),
      (DetailLevel.balanced, findsOneWidget, findsNothing),
      (DetailLevel.detailed, findsOneWidget, findsOneWidget),
    ]) {
      UserSession()
        ..clear()
        ..shipType = ShipType.bulkCarrier
        ..fuelType = FuelType.hfo
        ..capacity = 60000
        ..dailyFuelTons = 30
        ..dailyDistanceNm = 320
        ..level = level;
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(key: ValueKey(level), imoNumber: '9074729'),
        ),
      );
      expect(find.textContaining('Karbon Yoğunluğu (CII'), scale);
      expect(find.text('Hesap Adımları'), steps);
      expect(find.text('Regülasyon Özeti'), steps);
      expect(find.textContaining('tahmindir'), findsOneWidget);
    }
    expect(find.text('30,00 ton HFO × 3,114 = 93,42 ton'), findsOneWidget);
    expect(
      find.text('A ≤ 0,86 · B ≤ 0,94 · C ≤ 1,06 · D ≤ 1,18'),
      findsOneWidget,
    );
  });

  testWidgets('Bilgi düzeyi profilden değiştirilir', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.tap(find.text('Dengeli'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detaylı').last);
    await tester.pumpAndSettle();
    expect(UserSession().level, DetailLevel.detailed);
  });

  testWidgets('Gemi bilgisi olmayan kullanıcı Dashboarddan ekleyebilir', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      const MaterialApp(home: DashboardScreen(imoNumber: '9074729')),
    );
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
    expect(find.text('CII bu gemi türüne uygulanmaz'), findsOneWidget);
    expect(find.text('Kapsam dışı'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), '10');
    await tester.pump();
    expect(find.text('32,1 ton'), findsOneWidget);
  });

  testWidgets('Liman ekranı yakıta uyan Singapur indirimini söyler', (
    tester,
  ) async {
    usePhoneScreen(tester);
    for (final (fuel, engine, text) in [
      (FuelType.hfo, LngEngine.ottoMedium, 'indirim yok'),
      (FuelType.methanol, LngEngine.ottoMedium, '%30 satırına'),
      (FuelType.lng, LngEngine.ottoMedium, '%20 satırına'),
      (FuelType.lng, LngEngine.dieselSlow, '%30 satırına'),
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

  testWidgets('Mantıksız değerlerle skor ve belge verilmez', (tester) async {
    usePhoneScreen(tester);
    UserSession()
      ..shipType = ShipType.bulkCarrier
      ..fuelType = FuelType.hfo
      ..capacity = 60000;
    await tester.pumpWidget(
      const MaterialApp(home: DashboardScreen(imoNumber: '9074729')),
    );
    for (final (fuel, distance, message) in [
      ('0,01', '320', 'çok az görünüyor'),
      ('30', '5', 'çok fazla görünüyor'),
      ('30', '5000', 'en fazla 1.000 olabilir'),
      ('3000', '320', 'en fazla 500 olabilir'),
    ]) {
      await tester.enterText(find.byType(TextField).at(0), fuel);
      await tester.enterText(find.byType(TextField).at(1), distance);
      await tester.pump();
      expect(find.textContaining(message), findsOneWidget, reason: message);
      expect(find.textContaining('Durum:'), findsNothing);
      expect(UserSession().dailyCii(DateTime.now().year), isNull);
    }
    await tester.enterText(find.byType(TextField).at(0), '30');
    await tester.pump();
    expect(find.textContaining('Durum:'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(home: CalculatorScreen(fuelTons: 1, distanceNm: 9000)),
    );
    expect(find.textContaining('uyumlu görünmüyor'), findsOneWidget);
    expect(find.textContaining('puan)'), findsNothing);
  });

  testWidgets('Küçük feribota EU ETS maliyeti yazılmaz', (tester) async {
    usePhoneScreen(tester);
    UserSession()
      ..shipType = ShipType.roRoPassenger
      ..fuelType = FuelType.mgo
      ..capacity = 3000
      ..dailyFuelTons = 10
      ..dailyDistanceNm = 200;
    await tester.pumpWidget(
      const MaterialApp(home: DashboardScreen(imoNumber: '9074729')),
    );
    expect(find.text('Kapsam dışı'), findsOneWidget);
    expect(find.textContaining('5.000 GT altındaki gemilere'), findsOneWidget);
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

  testWidgets('Dashboard kayıtlı gemiyi gösterir, hatalı yakıtı reddeder', (
    tester,
  ) async {
    usePhoneScreen(tester);
    UserSession()
      ..shipName = 'Karadeniz Yıldızı'
      ..shipType = ShipType.tanker
      ..fuelType = FuelType.hfo
      ..capacity = 60000;
    await tester.pumpWidget(
      const MaterialApp(home: DashboardScreen(imoNumber: '9074729')),
    );
    expect(find.text('Karadeniz Yıldızı'), findsOneWidget);
    expect(find.text('IMO: 9074729'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '60,5');
    await tester.pump();
    expect(find.text('188,4 ton'), findsOneWidget);
    expect(find.text('Skor için günlük mesafeyi girin'), findsOneWidget);

    for (final bad in ['-50', '0', 'abc']) {
      await tester.enterText(find.byType(TextField).first, bad);
      await tester.pump();
      expect(find.text("0'dan büyük bir sayı girin"), findsOneWidget);
      expect(find.text('Skor için yakıt tüketimini girin'), findsOneWidget);
      expect(find.text('188,4 ton'), findsNothing);
    }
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
      DashboardScreen(imoNumber: '9074729'),
      CalculatorScreen(fuelTons: 30, distanceNm: 320),
      InsuranceRiskScreen(),
      ProfileScreen(),
    ]) {
      await tester.pumpWidget(MaterialApp(home: screen));
      expect(find.textContaining(claims), findsNothing, reason: '$screen');
    }
  });

  testWidgets('Sertifika yalnızca yeterli skorla indirilebilir', (
    tester,
  ) async {
    usePhoneScreen(tester);
    for (final (fuel, allowed) in [
      (null, false),
      (30.0, false),
      (25.0, true),
    ]) {
      UserSession()
        ..imoNumber = '9074729'
        ..shipType = ShipType.bulkCarrier
        ..fuelType = FuelType.hfo
        ..capacity = 60000
        ..dailyFuelTons = fuel
        ..dailyDistanceNm = 320;
      await tester.pumpWidget(
        MaterialApp(home: CertificateScreen(key: UniqueKey())),
      );
      expect(find.text('9074729'), findsOneWidget);
      expect(find.text('60.000 DWT'), findsOneWidget);
      expect(find.text('Düzenleme tarihi'), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('PDF BELGESİNİ İNDİR'),
          matching: find.bySubtype<FilledButton>(),
        ),
      );
      expect(button.onPressed != null, allowed, reason: '$fuel');
    }
  });

  testWidgets('PDF Türkçe karakterlerle üretilir', (tester) async {
    UserSession()
      ..imoNumber = '9074729'
      ..shipName = 'Karadeniz Yıldızı ŞĞİÜÖÇ şğıüöç'
      ..shipType = ShipType.roRoPassenger
      ..fuelType = FuelType.methanol
      ..capacity = 20000
      ..dailyFuelTons = 30
      ..dailyDistanceNm = 400;
    final cii = UserSession().dailyCii(2027)!;
    final bytes = await tester.runAsync(
      () => buildCertificatePdf(
        rows: certificateRows(cii, DateTime(2027, 1, 5)),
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
    expect(find.textContaining('Durum:'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), '28');
    await tester.pump();

    await tester.tap(find.text('Geçmiş'));
    await tester.pumpAndSettle();
    expect(find.byType(ScoreChart), findsOneWidget);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Hesabı Sil'), findsNothing);
    expect(find.text('Örnekten Çık'), findsOneWidget);

    await tester.tap(find.text('Ana Ekran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesap Aç'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(UserSession().shipType, isNull);

    await tester.runAsync(() => AccountStore.login('9074729', 'deneme1'));
    expect(UserSession().shipName, 'Martı');
    expect(UserSession().records, isEmpty);
  });

  testWidgets('Geri tuşu önce ana ekrana döner; geniş ekranda menü soldadır', (
    tester,
  ) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      const MaterialApp(home: HomeShell(imoNumber: '9074729')),
    );
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.text('Geçmiş'));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(DashboardScreen), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
