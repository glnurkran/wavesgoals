import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../models/daily_record.dart';
import '../models/user_session.dart';
import '../services/account_store.dart';
import '../services/calculation_steps.dart';
import '../services/emissions.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/class_card.dart';
import '../widgets/content_width.dart';
import '../widgets/efficiency_tips.dart';
import '../widgets/home_app_bar.dart';
import '../widgets/info_cards.dart';
import '../widgets/record_dialog.dart';
import '../widgets/score_chart.dart';
import 'home_shell.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'ship_details_screen.dart';

/// Geminin durumu tek bakışta: sınıf, üç sayı, değişim ve bir öneri.
class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  int? _year;

  Future<void> _enterToday() async {
    final saved = await showRecordDialog(
      context,
      record: UserSession().recordOn(DateTime.now()),
    );
    if (saved != null && mounted) setState(() {});
  }

  Future<void> _enterShip() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ShipDetailsScreen()),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final session = UserSession();
    final hasShip = session.shipType != null && session.fuelType != null;
    final hasToday = session.recordOn(DateTime.now()) != null;

    return Scaffold(
      appBar: HomeAppBar(context.tr('Özet', 'Summary')),
      floatingActionButton: hasShip
          ? FloatingActionButton.extended(
              onPressed: _enterToday,
              backgroundColor: const Color(0xFF023E8A),
              foregroundColor: Colors.white,
              icon: Icon(hasToday ? Icons.edit : Icons.add),
              label: Text(
                hasToday
                    ? context.tr('Bugünü Düzenle', "Edit Today's Data")
                    : context.tr('Bugünün Verisini Gir', "Enter Today's Data"),
              ),
            )
          : null,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          final main = _main(hasShip);
          final side = _side();
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            child: ContentWidth(
              maxWidth: wide ? 1120 : 640,
              child: wide && side.isNotEmpty
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _column(main)),
                        const SizedBox(width: 20),
                        Expanded(child: _column(side)),
                      ],
                    )
                  : _column([...main, ...side]),
            ),
          );
        },
      ),
    );
  }

  Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (index, child) in children.indexed) ...[
        if (index > 0) const SizedBox(height: 16),
        child,
      ],
    ],
  );

  List<Widget> _main(bool hasShip) {
    final session = UserSession();
    final years = session.recordYears;
    final year = years.contains(_year) ? _year! : session.mainYear;
    final summary = session.yearSummary(year);
    final cii = session.yearCii(summary);
    return [
      if (session.isDemo) _buildDemoBanner(),
      _buildShipHeader(),
      if (!hasShip)
        _buildPrompt(
          Icons.directions_boat,
          context.tr('Gemi bilgileri girilmemiş', 'Ship details not entered'),
          context.tr('Gemi Bilgilerini Gir', 'Enter Ship Details'),
          _enterShip,
        )
      else if (summary.records.isEmpty)
        _buildPrompt(
          Icons.edit_calendar,
          context.tr('Henüz kayıt yok', 'No records yet'),
          context.tr('İlk Veriyi Gir', 'Enter First Data'),
          _enterToday,
        )
      else ...[
        if (cii != null)
          ClassCard(cii: cii, caption: _buildCaption(years, summary))
        else
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCaption(years, summary),
                const SizedBox(height: 8),
                Text(missingClassReason(summary)),
              ],
            ),
          ),
        _buildNumbers(summary),
      ],
    ];
  }

  List<Widget> _side() {
    final session = UserSession();
    if (session.records.isEmpty) return const [];
    final points = session.scorePoints;
    final recent = points.skip(points.length > 30 ? points.length - 30 : 0);
    final last = session.lastSeaRecord;
    final lastCii = last == null ? null : session.recordCii(last);
    return [
      if (recent.length > 1) ScoreChart(points: recent.toList()),
      if (last != null && lastCii != null && lastCii.plausible)
        _buildTip(last, lastCii),
      DetailsCard(
        icon: Icons.calculate_outlined,
        title: context.tr('Nasıl hesaplandı?', 'How is it calculated?'),
        children: [
          Text(
            context.tr(
              'Son kayıt: ${formatDate(session.records.last.date)}',
              'Latest record: ${formatDate(session.records.last.date)}',
            ),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          for (final (title, formula) in calculationSteps(
            session.records.last,
          )) ...[
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontSize: 12, color: mutedText)),
            Text(formula),
          ],
          const SizedBox(height: 16),
          Text(etsAssumption(), style: const TextStyle(color: mutedText)),
          const SizedBox(height: 8),
          Text(
            context.tr(
              'Yıllık sınıf, girilen günlerin toplamıyla hesaplanır. Hız karşılaştırmasında tüketimin hızın karesiyle değiştiği, LNG için ${session.lngEngine.label} motorda ${formatPercent(session.lngEngine.slipPercent, decimals: 1)} metan kaçağı kabul edilir.',
              'The annual class is based on the total of the days entered. Speed comparisons assume consumption changes with the square of speed; LNG assumes ${formatPercent(session.lngEngine.slipPercent, decimals: 1)} methane slip (${session.lngEngine.label} engine).',
            ),
            style: const TextStyle(color: mutedText),
          ),
        ],
      ),
      OceanAndRulesCard(co2: session.records.last.co2),
    ];
  }

  Widget _buildShipHeader() {
    final session = UserSession();
    final type = session.shipType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          session.shipName ??
              context.tr('Gemi adı girilmedi', 'Ship name not entered'),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        Text(
          [
            'IMO ${session.imoNumber ?? '-'}',
            if (type != null) type.label,
            if (session.capacity != null)
              '${formatNumber(session.capacity!)} ${type?.capacityUnit ?? ''}',
          ].join(' · '),
          style: const TextStyle(color: mutedText),
        ),
      ],
    );
  }

  Widget _buildCaption(List<int> years, YearSummary summary) {
    final days = summary.records.length;
    final text = Text(
      context.tr('yıllık sınıf, $days gün', 'annual class, $days days'),
      style: const TextStyle(color: mutedText),
    );
    if (years.length < 2) {
      return Text(
        context.tr(
          '${summary.year} yıllık sınıf, $days gün',
          '${summary.year} annual class, $days days',
        ),
        style: const TextStyle(color: mutedText),
      );
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        DropdownButton<int>(
          value: summary.year,
          underline: const SizedBox.shrink(),
          items: [
            for (final year in years)
              DropdownMenuItem(value: year, child: Text('$year')),
          ],
          onChanged: (year) => setState(() => _year = year),
        ),
        text,
      ],
    );
  }

  Widget _buildNumbers(YearSummary summary) {
    final session = UserSession();
    final ton = context.tr('ton', 't');
    final ets = session.shipType?.etsApplies(session.capacity) ?? true;
    final numbers = [
      (
        Icons.local_gas_station_outlined,
        context.tr('Yakıt', 'Fuel'),
        '${formatNumber(summary.fuelTons, decimals: summary.fuelTons < 1000 ? 1 : 0)} $ton',
      ),
      (
        Icons.cloud_outlined,
        'CO₂',
        '${formatNumber(summary.co2, decimals: summary.co2 < 1000 ? 1 : 0)} $ton',
      ),
      (
        Icons.euro,
        'EU ETS',
        ets
            ? '${formatNumber(etsCost(summary.ghg, VoyageScope.insideEu, summary.year, session.carbonPrice))} €'
            : context.tr('Kapsam dışı', 'Out of scope'),
      ),
    ];
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (icon, label, value) in numbers)
            Expanded(
              child: Column(
                children: [
                  Icon(icon, color: const Color(0xFF023E8A)),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: mutedText, fontSize: 13),
                  ),
                  Text(
                    value,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTip(DailyRecord record, CiiResult cii) => AppCard(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.lightbulb_outline, color: Color(0xFFBF360C)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(speedTip(record, cii)),
              if (HomeShell.of(context) case final shell?)
                TextButton.icon(
                  onPressed: () => shell.open(HomeTab.analysis),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: Text(context.tr('Analizde aç', 'Open in Analysis')),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildPrompt(
    IconData icon,
    String text,
    String action,
    VoidCallback onPressed,
  ) => AppCard(
    child: Column(
      children: [
        const SizedBox(height: 8),
        Icon(icon, size: 48, color: const Color(0xFF023E8A)),
        const SizedBox(height: 12),
        Text(text, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 50),
          ),
          child: Text(action),
        ),
      ],
    ),
  );

  Widget _buildDemoBanner() => Container(
    padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8E1),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.amber),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            context.tr('Örnek veri, kaydedilmez', 'Sample data, not saved'),
          ),
        ),
        TextButton(
          onPressed: _leaveDemo,
          child: Text(context.tr('Hesap Aç', 'Sign Up')),
        ),
      ],
    ),
  );

  Future<void> _leaveDemo() async {
    await AccountStore.logout();
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
    navigator.push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
  }
}
