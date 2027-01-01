import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/user_session.dart';
import 'dart:async';
import 'dashboard_screen.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 1), () {
      if (!mounted) return;
      // Açık kalan oturum varsa giriş ekranı atlanır.
      final imo = UserSession().imoNumber;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => imo == null
              ? const LoginScreen()
              : DashboardScreen(imoNumber: imo),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // BURASI DEĞİŞTİ: Artık internete değil, senin assets klasörüne bakıyor
          Image.asset(
            'assets/ship_background.jpg',
            fit: BoxFit.cover,
            // Görsel yüklenene kadar siyah arka plan gösterir, hata verirse boş bırakmaz
            errorBuilder: (context, error, stackTrace) {
              return Container(color: const Color(0xFF0D1B2A));
            },
          ),
          Container(color: Colors.black.withOpacity(0.5)),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.directions_boat_filled,
                size: 100,
                color: Color(0xFF2ECC71),
              ),
              const SizedBox(height: 20),
              const Text(
                "WavesGoals",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 3,
                ),
              ),
              Text(
                context.tr(
                  "Yeşil Yakıt ve Emisyon Takibi",
                  "Green Fuel and Emissions Tracking",
                ),
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 50),
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2ECC71)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
