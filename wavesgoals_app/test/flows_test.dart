import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wavesgoals/models/user_session.dart';
import 'package:wavesgoals/screens/calculator_screen.dart';
import 'package:wavesgoals/screens/certificate_screen.dart';
import 'package:wavesgoals/screens/dashboard_screen.dart';
import 'package:wavesgoals/screens/insurance_risk_screen.dart';
import 'package:wavesgoals/screens/login_screen.dart';
import 'package:wavesgoals/screens/profile_screen.dart';
import 'package:wavesgoals/screens/register_screen.dart';
import 'package:wavesgoals/services/certificate_pdf.dart';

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

  testWidgets('Dashboard kayıtlı gemiyi gösterir, hatalı yakıtı reddeder', (
    tester,
  ) async {
    ignoreNetworkImageErrors();
    usePhoneScreen(tester);
    UserSession().shipName = 'Karadeniz Yıldızı';
    await tester.pumpWidget(
      const MaterialApp(home: DashboardScreen(imoNumber: '9074729')),
    );
    expect(find.text('Karadeniz Yıldızı'), findsOneWidget);
    expect(find.text('9074729'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '60,5');
    await tester.pump();
    expect(find.text('82'), findsOneWidget);

    for (final bad in ['-50', '0', 'abc']) {
      await tester.enterText(find.byType(TextField), bad);
      await tester.pump();
      expect(find.text("0'dan büyük bir sayı girin"), findsOneWidget);
      expect(find.text('Skor için yakıt tüketimini girin'), findsOneWidget);
    }
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.text('0.0 Ton'), findsOneWidget);
  });

  for (final (name, screen, button, type) in [
    (
      'Analiz',
      const CalculatorScreen(),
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
    for (final (score, allowed) in [(0, false), (42, false), (64, true)]) {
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
