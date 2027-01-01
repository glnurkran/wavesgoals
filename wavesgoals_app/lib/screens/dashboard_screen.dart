import 'package:flutter/material.dart';
import 'calculator_screen.dart';
import 'certificate_screen.dart';
import 'port_incentives_screen.dart';
import 'insurance_risk_screen.dart';
import 'profile_screen.dart';
import '../models/user_session.dart';
import '../utils/validators.dart';

class DashboardScreen extends StatefulWidget {
  final String imoNumber;
  const DashboardScreen({super.key, required this.imoNumber});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // --- DINAMIK DEĞİŞKENLER (ZERO INITIALIZATION) ---
  double yakitTuketimi = 0.0;
  int impactScore = 0; // Başlangıçta 0
  String shipClass = "-"; // Başlangıçta belirsiz
  double etsSavings = 0.0;
  double co2Saved = 0.0;
  Color scoreColor = Colors.grey; // Başlangıç rengi
  String? _fuelError;

  // --- HESAPLAMA FONKSIYONU ---
  void _calculateMetrics(String value) {
    final input = parsePositiveNumber(value);

    setState(() {
      if (input == null) {
        // Geçersiz girişte eski sonuç ekranda kalmasın.
        _fuelError = value.trim().isEmpty ? null : "0'dan büyük bir sayı girin";
        yakitTuketimi = co2Saved = etsSavings = 0;
        impactScore = 0;
        shipClass = "-";
        scoreColor = Colors.grey;
        return;
      }
      _fuelError = null;
      yakitTuketimi = input;
      co2Saved = input * 3.11 * 0.15;
      etsSavings = co2Saved * 85;

      if (input <= 60) {
        impactScore = 96;
        shipClass = "A+";
        scoreColor = const Color(0xFF2ECC71);
      } else if (input <= 100) {
        impactScore = 82;
        shipClass = "A";
        scoreColor = Colors.greenAccent;
      } else if (input <= 160) {
        impactScore = 64;
        shipClass = "B";
        scoreColor = Colors.orangeAccent;
      } else {
        impactScore = 42;
        shipClass = "C";
        scoreColor = Colors.redAccent;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = UserSession();
    final shipName = session.shipName ?? "Gemi adı girilmedi";

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            ),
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
                score: impactScore,
                shipClass: shipClass,
                color: scoreColor,
                imoNumber: widget.imoNumber,
                shipName: shipName,
              ),
              const SizedBox(height: 20),

              TextField(
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Color(0xFF023E8A),
                ),
                decoration: InputDecoration(
                  labelText: "Günlük Yakıt Tüketimi (Ton)",
                  errorText: _fuelError,
                  labelStyle: const TextStyle(
                    color: Color(0xFF023E8A),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  prefixIcon: const Icon(
                    Icons.gas_meter,
                    color: Color(0xFF023E8A),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: _calculateMetrics,
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  _StatCard(
                    title: "EU ETS Tasarrufu",
                    value: "\$${etsSavings.toStringAsFixed(0)}",
                    icon: Icons.account_balance_wallet,
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 16),
                  _StatCard(
                    title: "CO2 Engellenen",
                    value: "${co2Saved.toStringAsFixed(1)} Ton",
                    icon: Icons.eco,
                    color: Colors.green,
                  ),
                ],
              ),

              _EmissionTrendChart(currentConsumption: yakitTuketimi),
              const SizedBox(height: 25),

              _EfficiencyRecommendations(shipClass: shipClass),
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
                "Metanol vs Fuel Oil Kıyaslama",
                Icons.compare_arrows,
                CalculatorScreen(
                  dailyFuelConsumption: yakitTuketimi > 0 ? yakitTuketimi : null,
                ),
                Colors.blueGrey,
              ),
              _buildMenuButton(
                context,
                "Liman Teşvikleri",
                "Green Priority & İndirimler",
                Icons.map,
                const PortIncentivesScreen(),
                Colors.orange,
              ),
              _buildMenuButton(
                context,
                "P&I Risk Analizi",
                "Sigorta prim indirimi raporu",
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
                  guncelSkor: impactScore,
                  gemiAdi: shipName,
                  imoNumber: widget.imoNumber,
                  yakitTipi: session.fuelType ?? "Belirtilmedi",
                ),
                const Color(0xFF2ECC71),
              ),

              _MarineLifeAwareness(score: impactScore),
              const _GreenNewsFeed(),
              const SizedBox(height: 30),
              const _FooterLegalSection(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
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
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => target),
        ),
      ),
    );
  }
}

// --- TÜM EKSİK YARDIMCI SINIFLAR BURADA ---

class _EfficiencyRecommendations extends StatelessWidget {
  final String shipClass;
  const _EfficiencyRecommendations({required this.shipClass});

  @override
  Widget build(BuildContext context) {
    if (shipClass == "-" || shipClass == "A+") {
      return Container();
    }

    List<Map<String, dynamic>> recommendations = [];
    if (shipClass == "C") {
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
    } else if (shipClass == "B") {
      recommendations = [
        {
          "icon": Icons.thermostat,
          "text": "Atık ısı geri kazanım sistemini kontrol edin.",
        },
        {"icon": Icons.schedule, "text": "Rota optimizasyonu kullanın."},
      ];
    } else if (shipClass == "A") {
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
                "Gemi verimliliği optimum seviyeye yakın.",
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
  final int score;
  final String shipClass;
  final Color color;
  final String imoNumber;
  final String shipName;

  const _VisualScoreCard({
    required this.score,
    required this.shipClass,
    required this.color,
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
          image: NetworkImage(
            'https://images.unsplash.com/photo-1524522173746-f628baad3644?q=80&w=1000',
          ),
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
            "$score",
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            shipClass == "-"
                ? "Skor için yakıt tüketimini girin"
                : "Durum: ${score > 70 ? 'Mükemmel' : 'Geliştirilmeli'} (Sınıf $shipClass)",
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

class _EmissionTrendChart extends StatelessWidget {
  final double currentConsumption;
  const _EmissionTrendChart({required this.currentConsumption});

  @override
  Widget build(BuildContext context) {
    // Örnek geçmiş verileri (sabit)
    final List<double> history = [95, 110, 105, 98];
    // Güncel veriyi sona ekle
    final List<double> data = [...history, currentConsumption];

    // Ölçekleme için maksimum değeri makul bir seviyede tut (örn: 200)
    // Böylece 100 girince orta boy, 200 girince tam boy olur
    const double maxScale = 200.0;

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
          const Text(
            "Emisyon Trendi (Son 5 Gün)",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: data.asMap().entries.map((entry) {
              int index = entry.key;
              double val = entry.value;
              bool isCurrent = index == data.length - 1;

              // Yükseklik hesaplama (max 100px)
              double height = (val / maxScale * 100).clamp(10, 100);

              return Tooltip(
                message: "${val.toStringAsFixed(1)} Ton",
                child: Column(
                  children: [
                    Container(
                      width: 20,
                      height: height,
                      decoration: BoxDecoration(
                        // Güncel değer yüksekse kırmızı, düşükse yeşil, normalse turuncu olabilir
                        // Şimdilik sadece güncel günü ayırmak için renk verelim
                        color: isCurrent
                            ? (val > 120
                                  ? Colors.redAccent
                                  : Colors.orangeAccent)
                            : Colors.blueGrey[100],
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isCurrent ? "Bugün" : "G-${4 - index}",
                      style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _MarineLifeAwareness extends StatelessWidget {
  final int score;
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
            "Verimlilik puanınız ($score) yükseldikçe deniz ekosistemi üzerindeki baskı azalmaktadır.",
            style: const TextStyle(color: Color(0xFF455A64), fontSize: 13),
          ),
          const SizedBox(height: 15),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 8,
              backgroundColor: Colors.white,
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF0277BD),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Biodiversity Protection Index: %$score",
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF01579B),
            ),
          ),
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
        // Şık Veri Güvenliği Kartı (Kullanıcının Görseline Uygun)
        InkWell(
          onTap: () => _showLegals(context, "Veri ve Bağlantı Güvenliği", """
Bu uygulama uçtan uca şifreleme (E2EE) standartlarını kullanmaktadır.

GEMİ VERİLERİ:
- Tüm gemi telemetri verileri anlık olarak şifrelenir.
- Sunucularımızda saklanan veriler KVKK/GDPR uyumludur.
- Üçüncü taraflarla veri paylaşımı izniniz olmadan yapılmaz.

BAĞLANTI DURUMU:
Güvenli bağlantı (SSL/TLS 1.3) şu an aktiftir. Tüm sertifika doğrulamaları başarıyla tamamlandı.
          """),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9), // Açık yeşil arka plan
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.green, // Koyu yeşil ikon arka planı
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.security,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  "Veri Güvenliği: Aktif",
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.info_outline, color: Colors.green, size: 20),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Alt Linkler (KVKK vb.)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildLink(context, "KVKK Metni", """
KVKK AYDINLATMA METNİ

Veri Sorumlusu sıfatıyla, kişisel verilerinizin güvenliğine en üst düzeyde önem vermekteyiz.
6698 sayılı Kişisel Verilerin Korunması Kanunu ("KVKK") kapsamında, kişisel verileriniz:
1. Hukuka ve dürüstlük kurallarına uygun,
2. Doğru ve gerektiğinde güncel,
3. Belirli, açık ve meşru amaçlar için,
işlenmektedir.
            """),
            _buildTextDivider(),
            _buildLink(context, "Gizlilik", """
GİZLİLİK POLİTİKASI

WavesGoals olarak gizliliğinize saygı duyuyoruz.
- Konum verileriniz sadece sefer optimizasyonu için kullanılır.
- Yakıt tüketim verileri anonimleştirilerek istatistiksel amaçla saklanabilir.
- Çerezler sadece oturum sürekliliği için kullanılır.
            """),
            _buildTextDivider(),
            _buildLink(context, "Kullanım Şartları", """
KULLANIM ŞARTLARI

1. Bu uygulama sadece bilgilendirme ve analiz amaçlıdır.
2. Hesaplanan emisyon değerleri tahmini olup, resmi raporlarda doğrulama gerektirebilir.
3. Uygulamanın kötüye kullanımı hesabın askıya alınmasına neden olabilir.
            """),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          "v1.0.2 - WavesGoals © 2024",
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

class _GreenNewsFeed extends StatelessWidget {
  const _GreenNewsFeed();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 25),
        const Text(
          "Sektörel Haberler & Regülasyon",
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
          "Denizcilik karbon vergisi kapsamına alındı.",
        ),
        _buildNewsItem(
          Icons.waves,
          "Biyoçeşitlilik",
          "Mercan resiflerini koruma protokolü onaylandı.",
        ),
        _buildNewsItem(
          Icons.anchor,
          "Limanlar",
          "Rotterdam'da yeşil metanol teşviği artırıldı.",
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
