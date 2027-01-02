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
                  "Limanlar kendi ölçütlerini kullanır; WavesGoals skoru bu indirimleri etkilemez.",
                  "Ports use their own criteria; the WavesGoals score does not affect these discounts.",
                ),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr(
                  "Koşullar ${formatDate(_checkedOn)} tarihinde resmi sayfalardan alındı. Başvurmadan önce güncel tarifeyi kontrol edin.",
                  "Terms taken from the official pages on ${formatDate(_checkedOn)}. Check the current tariff before applying.",
                ),
                style: const TextStyle(color: mutedText, fontSize: 12),
              ),
              const SizedBox(height: 16),
              _ProgrammeCard(
                port: 'Rotterdam',
                programme: 'Environmental Ship Index (ESI)',
                description: context.tr(
                  "ESI puanı, liman ücretinin sürdürülebilirlik payında indirim sağlar. Puan, uluslararası ESI sistemine kaydolunca alınır.",
                  "The ESI score gives a discount on the sustainability component of seaport dues. Ships get a score by registering with the international ESI system.",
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
                  "ESI 81 ve üzeriyken NOx puanı da 60 ve üzeriyse indirim %120 olur.",
                  "With an ESI of 81 or more and a NOx score of 60 or more, the discount is 120%.",
                ),
                url: _rotterdamUrl,
              ),
              _ProgrammeCard(
                port: context.tr('Singapur', 'Singapore'),
                programme: 'Green Port Programme',
                description: context.tr(
                  "Limanda en fazla 4 gün kalan gemiye, kullandığı yakıta göre liman ücreti indirimi verilir.",
                  "Ships staying no more than 4 days get a discount on port dues based on the fuel they use.",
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
      return context.tr(
        "Yakıt türünü girerseniz geminize uyan satırı burada görürsünüz.",
        "Enter your fuel type to see which row applies to your ship.",
      );
    }
    final discount = singaporeDiscount(fuel, UserSession().lngEngine);
    return discount == null
        ? context.tr(
            "Yakıtınız ${fuel.name}: bu yakıt için indirim yok.",
            "Your fuel is ${fuel.name}: there is no discount for it.",
          )
        : context.tr(
            "Yakıtınız ${fuel.name}: ${formatPercent(discount)} satırına uyuyor görünüyor. Kararı liman verir.",
            "Your fuel is ${fuel.name}: it appears to match the ${formatPercent(discount)} row. The port decides.",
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
