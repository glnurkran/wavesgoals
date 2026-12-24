import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/user_session.dart';
import 'package:flutter_application_1/screens/login_screen.dart';

void main() {
  testWidgets('Splash ekranı uygulama adını gösterir ve girişe geçer',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MarineImpactApp());

    expect(find.text('WavesGoals'), findsOneWidget);

    // Splash 3 saniye sonra giriş ekranına yönlendirir.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('Giriş formu boş gönderilince doğrulama hatası verir',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.tap(find.text('Giriş Yap'));
    await tester.pump();

    expect(find.text('IMO Numarası gereklidir'), findsOneWidget);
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
}
