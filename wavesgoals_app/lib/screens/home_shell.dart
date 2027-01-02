import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import 'calculator_screen.dart';
import 'records_screen.dart';
import 'reports_screen.dart';
import 'scenarios_screen.dart';
import 'summary_screen.dart';

enum HomeTab { summary, records, analysis, scenarios, reports }

/// Giriş yapılınca açılan çatı: her biri tek iş yapan sekmeler.
/// Telefonda menü altta, geniş ekranda soldadır.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static HomeShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<HomeShellState>();

  @override
  State<HomeShell> createState() => HomeShellState();
}

class HomeShellState extends State<HomeShell> {
  HomeTab _tab = HomeTab.summary;
  int _revision = 0;
  final _voyageDraft = VoyageDraft();

  void open(HomeTab tab) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = tab);
  }

  /// Açık sekmeyi güncel bilgilerle yeniden kurar.
  void refresh() => setState(() => _revision++);

  Widget _screen() => KeyedSubtree(
    key: ValueKey((_tab, _revision)),
    child: switch (_tab) {
      HomeTab.summary => const SummaryScreen(),
      HomeTab.records => const RecordsScreen(),
      HomeTab.analysis => CalculatorScreen(draft: _voyageDraft),
      HomeTab.scenarios => const ScenariosScreen(),
      HomeTab.reports => const ReportsScreen(),
    },
  );

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, Icons.home, context.tr('Özet', 'Summary')),
      (
        Icons.calendar_month_outlined,
        Icons.calendar_month,
        context.tr('Kayıtlar', 'Records'),
      ),
      (
        Icons.compare_arrows,
        Icons.compare_arrows,
        context.tr('Analiz', 'Analysis'),
      ),
      (Icons.flag_outlined, Icons.flag, context.tr('Senaryo', 'Scenarios')),
      (
        Icons.picture_as_pdf_outlined,
        Icons.picture_as_pdf,
        context.tr('Raporlar', 'Reports'),
      ),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 720;

    return PopScope(
      // Geri tuşu önce Özet'e döner, oradan uygulamadan çıkar.
      canPop: _tab == HomeTab.summary,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) open(HomeTab.summary);
      },
      child: Scaffold(
        body: wide
            ? Row(
                children: [
                  SafeArea(
                    right: false,
                    child: NavigationRail(
                      backgroundColor: Colors.white,
                      selectedIndex: _tab.index,
                      onDestinationSelected: (index) =>
                          open(HomeTab.values[index]),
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
                selectedIndex: _tab.index,
                onDestinationSelected: (index) => open(HomeTab.values[index]),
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
