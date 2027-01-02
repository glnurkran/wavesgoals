import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/user_session.dart';
import 'calculator_screen.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';

/// Giriş yapılınca açılan çatı: dört ana ekran ve aralarındaki menü.
/// Telefonda menü altta, geniş ekranda soldadır.
class HomeShell extends StatefulWidget {
  final String imoNumber;
  const HomeShell({super.key, required this.imoNumber});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _select(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _index = index);
  }

  /// Ekran her açılışta yeniden kurulur; böylece diğer sekmelerde değişen
  /// gemi bilgisi, kayıt ve fiyat hemen yansır.
  Widget _screen() {
    final session = UserSession();
    return switch (_index) {
      0 => DashboardScreen(imoNumber: widget.imoNumber),
      1 => CalculatorScreen(
        fuelTons: session.dailyFuelTons,
        distanceNm: session.dailyDistanceNm,
      ),
      2 => const HistoryScreen(),
      _ => const ProfileScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, Icons.home, context.tr('Ana Ekran', 'Home')),
      (
        Icons.compare_arrows,
        Icons.compare_arrows,
        context.tr('Analiz', 'Analysis'),
      ),
      (Icons.timeline, Icons.timeline, context.tr('Geçmiş', 'History')),
      (Icons.person_outline, Icons.person, context.tr('Profil', 'Profile')),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 720;

    return PopScope(
      // Geri tuşu önce ana ekrana döner, oradan uygulamadan çıkar.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        body: wide
            ? Row(
                children: [
                  SafeArea(
                    right: false,
                    child: NavigationRail(
                      backgroundColor: Colors.white,
                      selectedIndex: _index,
                      onDestinationSelected: _select,
                      labelType: NavigationRailLabelType.all,
                      scrollable: true,
                      destinations: [
                        for (final (icon, selected, label) in items)
                          NavigationRailDestination(
                            icon: Icon(icon),
                            selectedIcon: Icon(selected),
                            label: Text(label),
                          ),
                      ],
                    ),
                  ),
                  Expanded(child: _screen()),
                ],
              )
            : _screen(),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                backgroundColor: Colors.white,
                selectedIndex: _index,
                onDestinationSelected: _select,
                destinations: [
                  for (final (icon, selected, label) in items)
                    NavigationDestination(
                      icon: Icon(icon),
                      selectedIcon: Icon(selected),
                      label: label,
                    ),
                ],
              ),
      ),
    );
  }
}
