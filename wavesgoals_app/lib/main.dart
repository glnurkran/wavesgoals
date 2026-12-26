import 'package:flutter/material.dart';
import './screens/splash_screen.dart';
// DİKKAT: Diğer ekranlar (dashboard, calculator vb.) sadece yönlendirme ile
// açılacağı için onları burada import etmek yerine sadece SplashScreen'i
// çağırmak yeterlidir. Fazladan importlar sarı hata (unused_import) verir.

void main() {
  runApp(const MarineImpactApp());
}

class MarineImpactApp extends StatelessWidget {
  const MarineImpactApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WavesGoals',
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
      // Başlangıç ekranını const olarak çağırıyoruz
      home: const SplashScreen(),
    );
  }
}
