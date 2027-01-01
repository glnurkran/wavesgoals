import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wavesgoals/models/user_session.dart';
import 'package:wavesgoals/screens/calculator_screen.dart';
import 'package:wavesgoals/screens/certificate_screen.dart';
import 'package:wavesgoals/screens/dashboard_screen.dart';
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
    expect(find.text('Geçerli bir e-posta giriniz'), findsOneWidget);
    expect(find.text('Lütfen yakıt türünü seçiniz'), findsOneWidget);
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
      const MaterialApp(home: DashboardScreen(imoNumber: '9074729')),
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
    expect(find.text('7.941 €'), findsOneWidget);

    await tester.ensureVisible(find.text('Sefer Analizi'));
    await tester.tap(find.text('Sefer Analizi'));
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
    expect(find.text('-1.509 €'), findsOneWidget);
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

  testWidgets('Liman ekranı skora göre uygunluğu gösterir', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      const MaterialApp(home: PortIncentivesScreen(score: 80)),
    );
    expect(find.text('Koşulu sağlıyorsunuz'), findsNWidgets(2));
    expect(find.text('5 puan eksik'), findsOneWidget);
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
    for (final (score, allowed) in [(null, false), (49, false), (50, true)]) {
      await tester.pumpWidget(
        MaterialApp(
          home: CertificateScreen(
            guncelSkor: score,
            gemiAdi: 'Karadeniz Yıldızı',
            imoNumber: '9074729',
            yakitTipi: 'LNG',
          ),
        ),
      );
      expect(find.text('9074729'), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('PDF BELGESİNİ İNDİR'),
          matching: find.bySubtype<FilledButton>(),
        ),
      );
      expect(button.onPressed != null, allowed, reason: '$score');
    }
  });

  testWidgets('PDF Türkçe karakterlerle üretilir', (tester) async {
    final bytes = await tester.runAsync(
      () => buildCertificatePdf(
        shipName: 'Karadeniz Yıldızı ŞĞİÜÖÇ şğıüöç',
        imoNumber: '9074729',
        fuelType: 'Metanol',
        score: 96,
      ),
    );
    expect(String.fromCharCodes(bytes!.take(4)), '%PDF');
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
}
