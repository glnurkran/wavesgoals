import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wavesgoals/models/user_session.dart';
import 'package:wavesgoals/screens/calculator_screen.dart';
import 'package:wavesgoals/screens/certificate_screen.dart';
import 'package:wavesgoals/screens/dashboard_screen.dart';
import 'package:wavesgoals/screens/insurance_risk_screen.dart';
import 'package:wavesgoals/screens/login_screen.dart';
import 'package:wavesgoals/screens/port_incentives_screen.dart';
import 'package:wavesgoals/screens/profile_screen.dart';
import 'package:wavesgoals/screens/register_screen.dart';
import 'package:wavesgoals/services/certificate_pdf.dart';
import 'package:wavesgoals/services/emissions.dart';

/// Testlerde ağ kapalı olduğu için Dashboard'un arka plan görseli yüklenemez.
void ignoreNetworkImageErrors() {
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception is! NetworkImageLoadException) {
      original?.call(details);
    }
  };
  addTearDown(() => FlutterError.onError = original);
}

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> settleFor(WidgetTester tester, int milliseconds) async {
  for (var t = 0; t < milliseconds; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> openFromHome(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => screen),
          ),
          child: const Text('aç'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('aç'));
  await tester.pumpAndSettle();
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

  setUp(() => UserSession().clear());

  testWidgets('Giriş oturumu doldurur, çıkış giriş ekranına döner', (
    tester,
  ) async {
    ignoreNetworkImageErrors();
    usePhoneScreen(tester);
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.enterText(find.byType(TextFormField).at(0), '9074729');
    await tester.enterText(find.byType(TextFormField).at(1), 'test');
    await tester.tap(find.text('Giriş Yap'));
    await settleFor(tester, 2000);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(UserSession().imoNumber, '9074729');

    await tester.tap(find.byType(CircleAvatar).first);
    await tester.pumpAndSettle();
    expect(find.text('IMO ID: 9074729'), findsOneWidget);

    await tester.ensureVisible(find.text('Oturumu Kapat'));
    await tester.tap(find.text('Oturumu Kapat'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(DashboardScreen), findsNothing);
    expect(find.byType(ProfileScreen), findsNothing);
    expect(UserSession().imoNumber, isNull);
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
    await settleFor(tester, 2000);
    expect(UserSession().shipType, 'Tanker');
    expect(UserSession().fuelType, 'LNG');
    expect(UserSession().capacity, 60000);
  });

  testWidgets('Aynı girdiler Dashboard ve Analitikte aynı sonucu verir', (
    tester,
  ) async {
    ignoreNetworkImageErrors();
    usePhoneScreen(tester);
    UserSession()
      ..shipType = 'Dökme Yük Gemisi'
      ..fuelType = 'HFO'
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
      fuel: FuelType.byName('HFO')!,
      fuelTons: 30,
      distanceNm: 320,
      year: DateTime.now().year,
    )!;
    expect(find.text('${cii.score}'), findsOneWidget);
    expect(find.text('93,4 ton'), findsOneWidget);
    expect(find.text('7.941 €'), findsOneWidget);

    await tester.ensureVisible(find.text('Analitik & Optimizasyon'));
    await tester.tap(find.text('Analitik & Optimizasyon'));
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

  testWidgets('Gemi bilgisi olmayan kullanıcı Dashboarddan ekleyebilir', (
    tester,
  ) async {
    ignoreNetworkImageErrors();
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
    ignoreNetworkImageErrors();
    usePhoneScreen(tester);
    UserSession()
      ..shipName = 'Karadeniz Yıldızı'
      ..shipType = 'Tanker'
      ..fuelType = 'HFO'
      ..capacity = 60000;
    await tester.pumpWidget(
      const MaterialApp(home: DashboardScreen(imoNumber: '9074729')),
    );
    expect(find.text('Karadeniz Yıldızı'), findsOneWidget);
    expect(find.text('9074729'), findsOneWidget);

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

  for (final (name, screen, button, type) in [
    (
      'Analiz',
      const CalculatorScreen(fuelTons: 30, distanceNm: 320),
      'STRATEJİK ANALİZİ ÇALIŞTIR',
      CalculatorScreen,
    ),
    (
      'Sigorta raporu',
      const InsuranceRiskScreen(),
      'Sigortacıya Rapor Gönder',
      InsuranceRiskScreen,
    ),
  ]) {
    testWidgets('$name sürerken geri tuşu ekranı kapatmaz', (tester) async {
      await openFromHome(tester, screen);
      await tester.ensureVisible(find.text(button));
      await tester.tap(find.text(button));
      await settleFor(tester, 300);
      await tester.binding.handlePopRoute();
      await settleFor(tester, 300);
      await tester.binding.handlePopRoute();
      await settleFor(tester, 3000);
      expect(find.byType(type), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  }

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
      final button = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('PDF BELGESİNİ İNDİR'),
          matching: find.bySubtype<ElevatedButton>(),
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
}
