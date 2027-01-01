import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/app_language.dart';
import 'screens/splash_screen.dart';
import 'services/account_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await AccountStore.restore();
  } catch (error, stack) {
    // Kayıtlar okunamazsa uygulama boş ekranda kalmasın, girişten başlasın.
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
  }
  runApp(const MarineImpactApp());
}

class MarineImpactApp extends StatelessWidget {
  const MarineImpactApp({super.key});

  @override
  Widget build(BuildContext context) {
    return LanguageScope(
      child: ValueListenableBuilder(
        valueListenable: appLanguage,
        builder: (context, language, home) => MaterialApp(
          title: 'WavesGoals',
          locale: Locale(language.name),
          supportedLocales: [
            for (final l in AppLanguage.values) Locale(l.name),
          ],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF006994), // Deniz Mavisi
              primary: const Color(0xFF023E8A), // Derin Okyanus
              secondary: const Color(0xFF00B4D8), // Açık Mavi
              tertiary: const Color(0xFF48CAE4), // Cam Göbeği
              surface: Colors.white,
            ),
            scaffoldBackgroundColor: const Color(
              0xFFF4F9FD,
            ), // Çok açık mavimsi gri
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF023E8A),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF023E8A),
                foregroundColor: Colors.white,
              ),
            ),
          ),
          home: home,
        ),
        child: const SplashScreen(),
      ),
    );
  }
}
