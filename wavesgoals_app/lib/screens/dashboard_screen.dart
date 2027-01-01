import 'package:flutter/material.dart';
import 'calculator_screen.dart';
import 'certificate_screen.dart';
import 'port_incentives_screen.dart';
import 'insurance_risk_screen.dart';
import 'profile_screen.dart';
import 'ship_details_screen.dart';
import '../models/user_session.dart';
import '../services/emissions.dart';
import '../utils/format.dart';
import '../utils/validators.dart';

class DashboardScreen extends StatefulWidget {
  final String imoNumber;
  const DashboardScreen({super.key, required this.imoNumber});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _fuelController = TextEditingController();
  final _distanceController = TextEditingController();

  @override
  void dispose() {
    _fuelController.dispose();
    _distanceController.dispose();
    super.dispose();
  }

  /// Ekranı açar; gemi bilgileri orada değişmiş olabileceği için dönüşte yeniler.
  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) setState(() {});
  }

  String? _inputError(TextEditingController controller) =>
      controller.text.trim().isEmpty ||
          parsePositiveNumber(controller.text) != null
      ? null
      : "0'dan büyük bir sayı girin";

  /// Skor yoksa kullanıcıya nedenini söyler.
  String _missingScoreReason(ShipType? type, double? fuel, double? distance) {
    if (type == null) return "Skor için gemi bilgilerini girin";
    if (type == ShipType.other) return "Bu gemi türü için CII hesaplanamıyor";
    if (!type.hasCii) return "CII bu gemi türüne uygulanmaz";
    if (UserSession().capacity == null) {
      return "Skor için gemi bilgilerini girin";
    }
    if (fuel == null) return "Skor için yakıt tüketimini girin";
    if (distance == null) return "Skor için günlük mesafeyi girin";
    return "CII 5.000 GT altındaki gemilere uygulanmaz";
  }

  @override
  Widget build(BuildContext context) {
    final session = UserSession();
    final shipName = session.shipName ?? "Gemi adı girilmedi";
    final shipType = ShipType.byLabel(session.shipType);
    final fuelType = FuelType.byName(session.fuelType);
    final capacity = session.capacity;
    final fuelTons = parsePositiveNumber(_fuelController.text);
    final distanceNm = parsePositiveNumber(_distanceController.text);
    final year = DateTime.now().year;

    final co2 = fuelType == null || fuelTons == null
        ? null
        : co2Tons(fuelType, fuelTons);
    final cii =
        shipType == null ||
            capacity == null ||
            fuelType == null ||
            fuelTons == null ||
            distanceNm == null
        ? null
        : calculateCii(
            shipType: shipType,
            capacity: capacity,
            fuel: fuelType,
            fuelTons: fuelTons,
            distanceNm: distanceNm,
            year: year,
          );

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: GestureDetector(
            onTap: () => _open(const ProfileScreen()),
            child: const CircleAvatar(
              backgroundImage: AssetImage('assets/images/marine_logo.jpeg'),
              backgroundColor: Colors.transparent,
            ),
          ),
        ),
        title: const Text(
          'WavesGoals Dashboard',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0D1B2A),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFCAF0F8), Color(0xFFF4F9FD)],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _VisualScoreCard(
                cii: cii,
                missingReason: _missingScoreReason(
                  shipType,
                  fuelTons,
                  distanceNm,
                ),
                imoNumber: widget.imoNumber,
                shipName: shipName,
              ),
              const SizedBox(height: 20),

              if (shipType == null || fuelType == null) ...[
                FilledButton.icon(
                  onPressed: () => _open(const ShipDetailsScreen()),
                  icon: const Icon(Icons.directions_boat),
                  label: const Text("Gemi Bilgilerini Gir"),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF023E8A),
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              _buildNumberField(
                "Günlük Yakıt Tüketimi (Ton)",
                Icons.gas_meter,
                _fuelController,
              ),
              const SizedBox(height: 12),
              _buildNumberField(
                "Günlük Mesafe (Deniz Mili)",
                Icons.explore,
                _distanceController,
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  _StatCard(
                    title: "Günlük CO₂ Emisyonu",
                    value: co2 == null
                        ? "-"
                        : "${formatNumber(co2, decimals: 1)} ton",
                    icon: Icons.cloud_outlined,
                    color: Colors.blueGrey,
                  ),
                  const SizedBox(width: 16),
                  _StatCard(
                    title: "Günlük EU ETS Maliyeti",
                    value: shipType != null && !shipType.hasEts
                        ? "Kapsam dışı"
                        : co2 == null
                        ? "-"
                        : "${formatNumber(etsCost(co2, VoyageScope.insideEu, year))} €",
                    icon: Icons.euro,
                    color: Colors.blue,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                "EU ETS maliyeti AB limanları arası sefer ve ton başına "
                "${formatNumber(assumedCarbonPrice)} € karbon fiyatı varsayımıyla "
                "hesaplanır.",
                style: TextStyle(fontSize: 11, color: Colors.blueGrey[600]),
              ),

              if (cii != null)
                _CiiCard(cii: cii, unit: shipType!.capacityUnit!, year: year),
              const SizedBox(height: 25),

              _EfficiencyRecommendations(grade: cii?.grade),
              const SizedBox(height: 25),

              const Text(
                " Operasyonel Araçlar",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0D1B2A),
                ),
              ),
              const SizedBox(height: 10),

              _buildMenuButton(
                context,
                "Analitik & Optimizasyon",
                "Sefer, hız ve yakıt karşılaştırması",
                Icons.compare_arrows,
                CalculatorScreen(fuelTons: fuelTons, distanceNm: distanceNm),
                Colors.blueGrey,
              ),
              _buildMenuButton(
                context,
                "Liman Teşvikleri",
                "Green Priority & İndirimler",
                Icons.map,
                PortIncentivesScreen(score: cii?.score),
                Colors.orange,
              ),
              _buildMenuButton(
                context,
                "P&I Güvenlik Değerlendirmesi",
                "Güvenlik öz değerlendirmesi ve PDF",
                Icons.admin_panel_settings,
                const InsuranceRiskScreen(),
                const Color(0xFF023E8A),
              ),

              // DÜZELTİLEN SERTİFİKA BUTONU (CONST KALDIRILDI)
              _buildMenuButton(
                context,
                "MIS Dijital Sertifika",
                "Skor Belgesi (PDF)",
                Icons.verified_user,
                CertificateScreen(
                  guncelSkor: cii?.score,
                  gemiAdi: shipName,
                  imoNumber: widget.imoNumber,
                  yakitTipi: session.fuelType ?? "Belirtilmedi",
                ),
                const Color(0xFF2ECC71),
              ),

              _MarineLifeAwareness(score: cii?.score),
              const _RegulationSummary(),
              const SizedBox(height: 30),
              const _FooterLegalSection(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumberField(
    String label,
    IconData icon,
    TextEditingController controller,
  ) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 16,
        color: Color(0xFF023E8A),
      ),
      decoration: InputDecoration(
        labelText: label,
        errorText: _inputError(controller),
        labelStyle: const TextStyle(
          color: Color(0xFF023E8A),
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
        prefixIcon: Icon(icon, color: const Color(0xFF023E8A)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _buildMenuButton(
    BuildContext context,
    String title,
    String sub,
    IconData icon,
    Widget target,
    Color iconBgColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.blueGrey.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconBgColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconBgColor, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: Color(0xFF023E8A),
          ),
        ),
        subtitle: Text(
          sub,
          style: TextStyle(fontSize: 12, color: Colors.blueGrey[400]),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 14,
          color: Color(0xFF0077B6),
        ),
        onTap: () => _open(target),
      ),
    );
  }
}

Color _gradeColor(CiiGrade grade) => switch (grade) {
  CiiGrade.a => const Color(0xFF2ECC71),
  CiiGrade.b => Colors.lightGreenAccent,
  CiiGrade.c => Colors.amber,
  CiiGrade.d => Colors.orangeAccent,
  CiiGrade.e => Colors.redAccent,
};

class _EfficiencyRecommendations extends StatelessWidget {
  final CiiGrade? grade;
  const _EfficiencyRecommendations({required this.grade});

  @override
  Widget build(BuildContext context) {
    if (grade == null) {
      return const SizedBox.shrink();
    }

    List<Map<String, dynamic>> recommendations = [];
    if (!grade!.compliant) {
      recommendations = [
        {
          "icon": Icons.cleaning_services,
          "text": "Gövde temizliği planlayın (Hull Cleaning).",
        },
        {
          "icon": Icons.speed,
          "text": "Ortalama hızı %10 azaltın (Slow Steaming).",
        },
        {"icon": Icons.build, "text": "Pervane parlatma işlemi uygulayın."},
      ];
    } else if (grade == CiiGrade.c) {
      recommendations = [
        {
          "icon": Icons.thermostat,
          "text": "Atık ısı geri kazanım sistemini kontrol edin.",
        },
        {"icon": Icons.schedule, "text": "Rota optimizasyonu kullanın."},
      ];
    } else {
      return Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.green.withOpacity(0.3)),
        ),
        child: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                "Gemi, istenen karbon yoğunluğundan daha iyi durumda.",
                style: TextStyle(color: Colors.green),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Verimlilik Önerileri",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFFE65100),
            ),
          ),
          const SizedBox(height: 15),
          ...recommendations
              .map(
                (rec) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Icon(
                        rec["icon"] as IconData,
                        color: const Color(0xFFE65100),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          rec["text"] as String,
                          style: TextStyle(
                            color: Colors.grey[800],
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ],
      ),
    );
  }
}

class _VisualScoreCard extends StatelessWidget {
  final CiiResult? cii;
  final String missingReason;
  final String imoNumber;
  final String shipName;

  const _VisualScoreCard({
    required this.cii,
    required this.missingReason,
    required this.imoNumber,
    required this.shipName,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF0077B6), Color(0xFF023E8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF023E8A).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 10),
          ),
        ],
        image: const DecorationImage(
          image: AssetImage('assets/ship_background.jpg'),
          fit: BoxFit.cover,
          opacity: 0.2, // Azaltılmış opaklık, yazı okunabilirliği için
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "WavesGoals Score™",
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 5),
          Text(
            shipName,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const Text(
            "IMO:",
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          Text(
            imoNumber, // Dinamik IMO
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Text(
            "${cii?.score ?? '-'}",
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: cii == null ? Colors.grey : _gradeColor(cii!.grade),
            ),
          ),
          Text(
            cii == null
                ? missingReason
                : "Durum: ${cii!.grade.description} (Sınıf ${cii!.grade.label})",
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
        ),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

/// Geminin karbon yoğunluğunu o yıl gereken değerle ve A–E sınıflarıyla gösterir.
class _CiiCard extends StatelessWidget {
  final CiiResult cii;
  final String unit;
  final int year;
  const _CiiCard({required this.cii, required this.unit, required this.year});

  @override
  Widget build(BuildContext context) {
    final difference = (cii.attained / cii.required - 1) * 100;
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Karbon Yoğunluğu (CII $year)",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final grade in CiiGrade.values)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: grade == cii.grade
                          ? _gradeColor(grade)
                          : Colors.blueGrey[50],
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      grade.label,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: grade == cii.grade
                            ? Colors.black87
                            : Colors.blueGrey,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text("Geminiz: ${formatNumber(cii.attained, decimals: 2)}"),
          Text("Gereken: ${formatNumber(cii.required, decimals: 2)}"),
          Text(
            "Gerekenden %${formatNumber(difference.abs(), decimals: 1)} "
            "${difference > 0 ? 'yüksek' : 'düşük'}",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            "Birim: g CO₂ / ($unit · deniz mili). Resmi sınıf bir yılın toplam "
            "verisiyle ve yalnızca 5.000 GT ve üzeri gemilere verilir; bu sonuç "
            "günlük veriden tahmindir.",
            style: TextStyle(fontSize: 11, color: Colors.blueGrey[600]),
          ),
        ],
      ),
    );
  }
}

class _MarineLifeAwareness extends StatelessWidget {
  final int? score;
  const _MarineLifeAwareness({required this.score});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFE1F5FE), // Light cyan background
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFB3E5FC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.waves, color: Color(0xFF0277BD), size: 28),
              const SizedBox(width: 12),
              const Text(
                "Ocean Health & Biodiversity",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF01579B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            "Daha az yakıt yakmak, denizlerin ısınmasına ve asitlenmesine yol açan CO₂ emisyonunu azaltır.",
            style: const TextStyle(color: Color(0xFF455A64), fontSize: 13),
          ),
          if (score != null) ...[
            const SizedBox(height: 15),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: score! / 100,
                minHeight: 8,
                backgroundColor: Colors.white,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF0277BD),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Skorunuz: $score / 100",
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF01579B),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FooterLegalSection extends StatelessWidget {
  const _FooterLegalSection();

  void _showLegals(BuildContext context, String title, String content) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(25),
          height: 400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Divider(),
              Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    content,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: () => _showLegals(context, "Verileriniz Nerede?", """
Bu sürüm bir prototiptir ve sunucusu yoktur.

- Girdiğiniz bilgiler yalnızca uygulama açıkken cihazınızın belleğinde tutulur. Çıkış yaptığınızda veya uygulamayı kapattığınızda silinir.
- Uygulama bu bilgileri hiçbir yere göndermez. Oluşturduğunuz PDF'leri paylaşmak sizin seçiminizdir.
- Şifreniz doğrulanmaz ve saklanmaz.
- Uygulama ek bir şifreleme yapmaz ve bir güvenlik denetiminden geçmemiştir.
          """),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE3F2FD),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.blueGrey,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.smartphone,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    "Verileriniz yalnızca bu cihazda",
                    style: TextStyle(
                      color: Colors.blueGrey,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                const Icon(
                  Icons.info_outline,
                  color: Colors.blueGrey,
                  size: 20,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Alt Linkler (KVKK vb.)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildLink(context, "KVKK", """
KVKK BİLGİLENDİRMESİ

Kayıt formu IMO numarası, gemi bilgileri, e-posta ve şifre ister. Bu bilgiler cihazın belleğinde işlenir; şifre saklanmaz, hiçbiri bir sunucuya aktarılmaz ve oturum kapanınca silinir.

Bu metin hukuki bir aydınlatma metni değildir. Uygulama gerçek kullanıcı verisi saklamaya başlamadan önce 6698 sayılı Kanun'a uygun bir metin hazırlanmalıdır.
            """),
            _buildTextDivider(),
            _buildLink(context, "Gizlilik", """
GİZLİLİK

- Uygulama konumunuzu kullanmaz.
- Yakıt ve mesafe verileriniz saklanmaz, istatistik için toplanmaz.
- Reklam veya izleme aracı yoktur.
            """),
            _buildTextDivider(),
            _buildLink(context, "Kullanım Şartları", """
KULLANIM ŞARTLARI

1. Bu uygulama bilgilendirme amaçlı bir prototiptir.
2. Emisyon, skor ve maliyet değerleri tahmindir; resmi raporlama, sigorta veya ticari kararlar için tek başına kullanılmamalıdır.
3. Liman teşvikleri örnek veridir.
            """),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          "v1.0.0 (prototip) - WavesGoals",
          style: TextStyle(color: Colors.grey, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildLink(BuildContext context, String text, String modalContent) {
    return GestureDetector(
      onTap: () => _showLegals(context, text, modalContent),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.black54,
          fontSize: 12,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }

  Widget _buildTextDivider() {
    return const Text("|", style: TextStyle(color: Colors.black26));
  }
}

class _RegulationSummary extends StatelessWidget {
  const _RegulationSummary();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 25),
        const Text(
          "Regülasyon Özeti",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0D1B2A),
          ),
        ),
        const SizedBox(height: 15),
        _buildNewsItem(
          Icons.euro,
          "EU ETS",
          "Denizcilik 2024'ten beri AB emisyon ticaret sisteminde. 2026'dan itibaren kapsamdaki emisyonun tamamı için ödeme gerekiyor.",
        ),
        _buildNewsItem(
          Icons.speed,
          "CII",
          "IMO'nun karbon yoğunluğu azaltım oranı 2027 için %13,625, 2030 için %21,5.",
        ),
        _buildNewsItem(
          Icons.local_gas_station,
          "FuelEU Maritime",
          "2025'ten beri AB limanlarına uğrayan 5.000 GT üzeri gemilerin yakıtına sera gazı yoğunluğu sınırı uygulanıyor.",
        ),
      ],
    );
  }

  Widget _buildNewsItem(IconData icon, String title, String subtitle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9), // Açık gri/mavi tonu
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, color: const Color(0xFF0D1B2A), size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF4B5563),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
