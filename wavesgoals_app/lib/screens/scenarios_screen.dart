import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/scenarios.dart';
import '../theme.dart';
import '../widgets/app_card.dart';
import '../widgets/content_width.dart';
import '../widgets/home_app_bar.dart';
import 'scenario_screen.dart';

/// Gerçek formüllerle çözülen alıştırmaların listesi.
class ScenariosScreen extends StatefulWidget {
  const ScenariosScreen({super.key});

  @override
  State<ScenariosScreen> createState() => _ScenariosScreenState();
}

class _ScenariosScreenState extends State<ScenariosScreen> {
  Future<void> _open(Scenario scenario) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ScenarioScreen(scenario: scenario)),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final solved = UserSession().solvedScenarios;
    const scenarios = Scenario.values;
    return Scaffold(
      appBar: HomeAppBar(context.tr('Senaryolar', 'Scenarios')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(
          maxWidth: 640,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(
                  '${solved.length} / ${scenarios.length} tamamlandı',
                  '${solved.length} / ${scenarios.length} completed',
                ),
                style: const TextStyle(color: mutedText),
              ),
              const SizedBox(height: 12),
              for (final scenario in scenarios) ...[
                AppCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    onTap: () => _open(scenario),
                    leading: solved.contains(scenario.name)
                        ? Icon(
                            Icons.check_circle,
                            color: successText,
                            semanticLabel: context.tr(
                              'Tamamlandı',
                              'Completed',
                            ),
                          )
                        : const Icon(Icons.flag_outlined),
                    title: Text(
                      scenario.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(scenario.brief),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
