import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/account_store.dart';
import '../services/emissions.dart';
import '../services/scenarios.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/content_width.dart';

/// Tek senaryo: plan seçilir, uygulanır ve sonuç hesabıyla gösterilir.
/// Sonuç, tahmin yürütülsün diye plan uygulanmadan yazılmaz.
class ScenarioScreen extends StatefulWidget {
  final Scenario scenario;
  const ScenarioScreen({super.key, required this.scenario});

  @override
  State<ScenarioScreen> createState() => _ScenarioScreenState();
}

class _ScenarioScreenState extends State<ScenarioScreen> {
  int _speed = 0;
  FuelType _fuel = FuelType.hfo;
  LngEngine _engine = LngEngine.ottoMedium;

  /// Uygulanan planlar, en yenisi sonda.
  final List<ScenarioPlan> _attempts = [];

  Scenario get _scenario => widget.scenario;

  bool _solves(ScenarioPlan plan) =>
      _scenario.evaluate(plan).goals.every((goal) => goal.met);

  void _apply() {
    final plan = ScenarioPlan(
      speedPercent: _speed,
      fuel: _fuel,
      engine: _engine,
    );
    setState(() => _attempts.add(plan));
    if (_solves(plan) && UserSession().solvedScenarios.add(_scenario.name)) {
      AccountStore.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_scenario.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(
          maxWidth: 640,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTask(),
              const SizedBox(height: 16),
              _buildPlan(),
              if (_attempts.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildResult(_attempts.last),
              ],
              if (_attempts.length > 1) ...[
                const SizedBox(height: 16),
                _buildAttempts(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTask() {
    final goals = _scenario.evaluate(const ScenarioPlan()).goals;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_scenario.brief),
          const SizedBox(height: 12),
          Text(
            context.tr('Hedef', 'Goal'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          for (final goal in goals)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.flag_outlined, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(goal.label)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlan() {
    final speed = ScenarioPlan(speedPercent: _speed).describe(withFuel: false);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('Planınız', 'Your plan'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (_scenario.choosesFuel) ...[
            DropdownButtonFormField<FuelType>(
              isExpanded: true,
              initialValue: _fuel,
              decoration: InputDecoration(
                labelText: context.tr('Yakıt Türü', 'Fuel Type'),
              ),
              items: [
                for (final fuel in FuelType.values)
                  DropdownMenuItem(value: fuel, child: Text(fuel.name)),
              ],
              onChanged: (fuel) => setState(() => _fuel = fuel!),
            ),
            if (_fuel == FuelType.lng)
              DropdownButtonFormField<LngEngine>(
                isExpanded: true,
                initialValue: _engine,
                decoration: InputDecoration(
                  labelText: context.tr('LNG Motor Türü', 'LNG Engine Type'),
                ),
                items: [
                  for (final engine in LngEngine.values)
                    DropdownMenuItem(
                      value: engine,
                      child: Text(
                        context.tr(
                          '${engine.label} (${formatPercent(engine.slipPercent, decimals: 1)} kaçak)',
                          '${engine.label} (${formatPercent(engine.slipPercent, decimals: 1)} slip)',
                        ),
                      ),
                    ),
                ],
                onChanged: (engine) => setState(() => _engine = engine!),
              ),
            const SizedBox(height: 16),
          ],
          Text(context.tr('Hız: $speed', 'Speed: $speed')),
          Slider(
            value: _speed.toDouble(),
            min: _scenario.minSpeedPercent.toDouble(),
            max: _scenario.maxSpeedPercent.toDouble(),
            divisions: _scenario.maxSpeedPercent - _scenario.minSpeedPercent,
            label: speed,
            semanticFormatterCallback: (value) => ScenarioPlan(
              speedPercent: value.round(),
            ).describe(withFuel: false),
            onChanged: (value) => setState(() => _speed = value.round()),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _apply,
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
            ),
            child: Text(context.tr('Planı Uygula', 'Apply Plan')),
          ),
        ],
      ),
    );
  }

  Widget _buildResult(ScenarioPlan plan) {
    final result = _scenario.evaluate(plan);
    final solved = _solves(plan);
    final next = _scenario.index + 1 < Scenario.values.length
        ? Scenario.values[_scenario.index + 1]
        : null;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            solved
                ? context.tr('Hedefe ulaşıldı', 'Goal reached')
                : context.tr('Hedefe ulaşılmadı', 'Goal not reached'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: solved ? successText : dangerText,
            ),
          ),
          Text(
            plan.describe(withFuel: _scenario.choosesFuel),
            style: const TextStyle(color: mutedText),
          ),
          const SizedBox(height: 8),
          for (final goal in result.goals)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    goal.met ? Icons.check_circle : Icons.cancel,
                    size: 20,
                    color: goal.met ? successText : dangerText,
                    semanticLabel: goal.met
                        ? context.tr('Sağlandı', 'Met')
                        : context.tr('Sağlanmadı', 'Not met'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(goal.label)),
                  const SizedBox(width: 12),
                  Text(
                    goal.result,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          const Divider(height: 24),
          Text(
            context.tr('Neden?', 'Why?'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          for (final (title, formula) in result.steps) ...[
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontSize: 12, color: mutedText)),
            Text(formula),
          ],
          if (solved) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _scenario.lesson,
                style: const TextStyle(color: successText),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => next == null
                  ? Navigator.pop(context)
                  : Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ScenarioScreen(scenario: next),
                      ),
                    ),
              icon: const Icon(Icons.arrow_forward),
              label: Text(
                next == null
                    ? context.tr('Senaryolara Dön', 'Back to Scenarios')
                    : context.tr('Sonraki Senaryo', 'Next Scenario'),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Önceki planlar yan yana görülsün diye: plan, sonuç ve hedef durumu.
  Widget _buildAttempts() => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('Denemeler', 'Attempts'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        for (final (index, plan) in _attempts.indexed.toList().reversed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _solves(plan) ? Icons.check_circle : Icons.cancel,
                  size: 18,
                  color: _solves(plan) ? successText : dangerText,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${index + 1}. ${plan.describe(withFuel: _scenario.choosesFuel)}',
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _scenario
                      .evaluate(plan)
                      .goals
                      .map((goal) => goal.result)
                      .join(' · '),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
