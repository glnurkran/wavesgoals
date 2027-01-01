import 'package:flutter/material.dart';
import 'icerik_ekran.dart';
import 'certificate_screen.dart';
import '../models/user_session.dart';
import 'profile_screen.dart'; // Profil ekranı için gerekli

class AnaEkran extends StatelessWidget {
  final String secilenSeviye;

  const AnaEkran({super.key, required this.secilenSeviye});

  // Seçilen seviyeye göre puan döndüren yardımcı metot
  int _getSeviyePuani() {
    switch (secilenSeviye) {
      case "Sade":
        return 75;
      case "Dengeli":
        return 88;
      case "Detaylı":
        return 96;
      default:
        return 70;
    }
  }

  @override
  Widget build(BuildContext context) {
    final int puan = _getSeviyePuani();
    String durum = "";
    Color skorRengi;

    if (puan >= 90) {
      durum = "Mükemmel (Sınıf A+)";
      skorRengi = const Color(0xFF4ADE80); // Canlı Yeşil
    } else if (puan >= 80) {
      durum = "Çok İyi (Sınıf A)";
      skorRengi = Colors.green[400]!;
    } else if (puan >= 70) {
      durum = "İyi (Sınıf B)";
      skorRengi = Colors.orange[600]!;
    } else {
      durum = "Geliştirilebilir";
      skorRengi = Colors.red[600]!;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // ÜST KISIM: BAŞLIK VE PROFİL BUTONU
            Padding(
              padding: const EdgeInsets.fromLTRB(25, 30, 25, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Gemi Operasyonları",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blueGrey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        "Bugün ne işine yarasın?",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.account_circle,
                      size: 40,
                      color: Color(0xFF1E293B),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ProfileScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // ORTA KISIM: KAYDIRILABİLİR KATEGORİLER
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 25.0),
                child: Column(
                  children: [
                    const SizedBox(height: 20),

                    // Kategori 1: Dijital Dünya
                    _anaKart(
                      context,
                      "Dijital Dünya",
                      "Teknoloji ve İnternet",
                      Icons.devices_other,
                      const Color(0xFFEFF6FF),
                    ),

                    // Kategori 2: SERTİFİKA BUTONU (GÜNCEL)
                    _anaKart(
                      context,
                      "MIS Dijital Sertifika",
                      "Resmi Uyum Raporunu Görüntüle ve İndir",
                      Icons.verified_user,
                      const Color(0xFFF0FDF4),
                      isCertificate: true,
                      canliPuan: puan,
                    ),

                    // Kategori 3: Sağlık
                    _anaKart(
                      context,
                      "Sağlık & Psikoloji",
                      "Zihin, beden, stres",
                      Icons.favorite_border,
                      const Color(0xFFFEF2F2),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // ALT KISIM: ESTETİK DURUM PANELİ (CYBER SHIELD & IMPACT SCORE)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(30),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // 1. Cyber Shield Status
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          color: Color(0xFF334155),
                          size: 20,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Cyber Shield Status: ACTIVE",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              Text(
                                "End-to-End Encryption & IMO MSC.428 Compliant",
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.blueGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.check_circle, color: Colors.green, size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),

                  // 2. Marine Impact Score™ Paneli (Görsel Tasarımlı)
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E293B), Color(0xFF334155)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "WavesGoals Score™",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "$puan",
                              style: TextStyle(
                                color: skorRengi,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              "Anlık Durum:",
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 10,
                              ),
                            ),
                            Text(
                              durum,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Geliştirilmiş Kart Widget'ı
  Widget _anaKart(
    BuildContext context,
    String baslik,
    String aciklama,
    IconData ikon,
    Color renk, {
    bool isCertificate = false,
    int canliPuan = 0,
  }) {
    return GestureDetector(
      onTap: () {
        if (isCertificate) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CertificateScreen(
                guncelSkor: canliPuan,
                gemiAdi: UserSession().shipName ?? "Gemi adı girilmedi",
                imoNumber: UserSession().imoNumber ?? "-",
                yakitTipi: UserSession().fuelType?.name ?? "Belirtilmedi",
              ),
            ),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  IcerikEkran(baslik: baslik, seviye: secilenSeviye),
            ),
          );
        }
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: renk,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    baslik,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    aciklama,
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ],
              ),
            ),
            Icon(ikon, size: 30, color: Colors.black26),
          ],
        ),
      ),
    );
  }
}
