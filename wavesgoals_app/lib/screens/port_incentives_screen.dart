import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/emissions.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/content_width.dart';

/// Limanların resmi sayfalarındaki koşullar. Değişince [_checkedOn] ile
/// birlikte güncellenmeli.
final _checkedOn = DateTime(2027, 1, 1);

const _rotterdamUrl =
    'https://www.portofrotterdam.com/en/sea-shipping/seaport-dues/environmental-ship-index-discount';
const _singaporeUrl =
    'https://www.mpa.gov.sg/finance-e-services/tariff-fees-and-charges/ocean-going-vessels/port-dues-concessions';

/// Çevreci gemilere indirim veren gerçek liman programları.
class PortIncentivesScreen extends StatelessWidget {
  const PortIncentivesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr("Yeşil Liman Programları", "Green Port Programmes"),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(
                  'Koşullar ${formatDate(_checkedOn)} tarihlidir.',
                  'Terms as of ${formatDate(_checkedOn)}.',
                ),
                style: const TextStyle(color: mutedText, fontSize: 12),
              ),
              const SizedBox(height: 16),
              _ProgrammeCard(
                port: 'Rotterdam',
                programme: 'Environmental Ship Index (ESI)',
                description: context.tr(
                  'Liman ücretinin sürdürülebilirlik payında indirim',
                  'Discount on the sustainability component of port dues',
                ),
                rows: [
                  for (final (score, discount) in [
                    ('1–21', 5),
                    ('21–31', 10),
                    ('31–41', 60),
                    ('41–61', 80),
                    (context.tr('61 ve üzeri', '61 and above'), 100),
                  ])
                    (
                      context.tr("ESI $score", "ESI $score"),
                      formatPercent(discount.toDouble()),
                    ),
                ],
                note: context.tr(
                  'ESI 81 ve NOx 60 üzerinde %120',
                  '120% with ESI above 81 and NOx above 60',
                ),
                url: _rotterdamUrl,
              ),
              _ProgrammeCard(
                port: context.tr('Singapur', 'Singapore'),
                programme: 'Green Port Programme',
                description: context.tr(
                  'En fazla 4 günlük kalışta liman ücreti indirimi',
                  'Discount on port dues for stays of up to 4 days',
                ),
                rows: [
                  (
                    context.tr(
                      "Sıfır karbonlu yakıt (ör. yeşil metanol, amonyak, B100)",
                      "Zero-carbon fuel (e.g. green methanol, ammonia, B100)",
                    ),
                    formatPercent(100),
                  ),
                  (
                    context.tr(
                      "Metanol, metan kaçağı en çok %1 olan LNG, B50–B99",
                      "Methanol, LNG with methane slip of at most 1%, B50–B99",
                    ),
                    formatPercent(30),
                  ),
                  (
                    context.tr("Diğer LNG, B24–B49", "Other LNG, B24–B49"),
                    formatPercent(20),
                  ),
                ],
                note: _singaporeNote(context),
                url: _singaporeUrl,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Kayıtlı yakıtın Singapur'daki karşılığı.
  String _singaporeNote(BuildContext context) {
    final fuel = UserSession().fuelType;
    if (fuel == null) {
      return context.tr('Yakıt türü girilmemiş', 'Fuel type not entered');
    }
    final discount = singaporeDiscount(fuel, UserSession().lngEngine);
    return discount == null
        ? context.tr(
            'Yakıtınız ${fuel.name}: indirim yok',
            'Your fuel is ${fuel.name}: no discount',
          )
        : context.tr(
            'Yakıtınız ${fuel.name}: ${formatPercent(discount)}',
            'Your fuel is ${fuel.name}: ${formatPercent(discount)}',
          );
  }
}

/// Singapur'un yakıt ölçütüne göre indirim (%); uygun değilse null.
double? singaporeDiscount(FuelType fuel, LngEngine engine) => switch (fuel) {
  FuelType.methanol => 30,
  FuelType.lng => engine.slipPercent <= 1 ? 30 : 20,
  _ => null,
};

class _ProgrammeCard extends StatelessWidget {
  final String port;
  final String programme;
  final String description;
  final List<(String, String)> rows;
  final String note;
  final String url;

  const _ProgrammeCard({
    required this.port,
    required this.programme,
    required this.description,
    required this.rows,
    required this.note,
    required this.url,
  });

  Future<void> _open(BuildContext context) async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // Tarayıcısı olmayan cihazlarda hata verir; aşağıda bildirilir.
    }
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            tr('Sayfa açılamadı: $url', 'Could not open the page: $url'),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              port,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(programme, style: const TextStyle(color: mutedText)),
            const SizedBox(height: 12),
            Text(description),
            const Divider(height: 24),
            for (final (condition, discount) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(condition)),
                    const SizedBox(width: 16),
                    Text(
                      discount,
                      style: const TextStyle(
                        color: successText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Text(note, style: const TextStyle(color: mutedText, fontSize: 13)),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _open(context),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: Text(context.tr("Resmi sayfa", "Official page")),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
