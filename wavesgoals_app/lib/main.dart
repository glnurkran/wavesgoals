import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/app_language.dart';
import 'screens/splash_screen.dart';
import 'services/account_store.dart';
import 'theme.dart';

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
          theme: appTheme,
          home: home,
        ),
        child: const SplashScreen(),
      ),
    );
  }
}
