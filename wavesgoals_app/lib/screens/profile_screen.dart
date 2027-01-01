import 'package:flutter/material.dart';
import '../models/user_session.dart';
import '../services/emissions.dart';
import '../utils/format.dart';
import 'login_screen.dart';
import 'ship_details_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _editShip() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ShipDetailsScreen()),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Session'dan verileri çek
    final session = UserSession();
    final String imoNo = session.imoNumber ?? "Tanımsız";
    final String shipName = session.shipName ?? "Gemi adı girilmedi";
    final String shipType = session.shipType ?? "Belirtilmedi";
    final String secilenSeviye = session.level ?? "Standart";

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text("Dijital Gemi Cüzdanı"),
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ÜST KISIM: PROFİL ÖZETİ
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(30),
              decoration: const BoxDecoration(
                color: Color(0xFF1E293B),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(30),
                ),
              ),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.person, size: 60, color: Colors.white),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    shipName, // Dinamik Gemi İsmi
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "IMO ID: $imoNo", // GİRİŞTEKİ IMO NUMARASI BURADA GÖZÜKÜR
                    style: const TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ORTA KISIM: İSTATİSTİKLER VE SERTİFİKALAR
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _bilgiSatiri("Gemi Tipi", shipType, Icons.directions_boat),
                  if (session.capacity != null)
                    _bilgiSatiri(
                      "Kapasite",
                      "${formatNumber(session.capacity!)} ${ShipType.byLabel(shipType)?.capacityUnit ?? ''}",
                      Icons.scale_outlined,
                    ),
                  _bilgiSatiri(
                    "Yakıt Türü",
                    session.fuelType ?? "Belirtilmedi",
                    Icons.local_gas_station_outlined,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _editShip,
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text("Gemi Bilgilerini Düzenle"),
                    ),
                  ),
                  _bilgiSatiri(
                    "Öğrenme Modu",
                    secilenSeviye,
                    Icons.school_outlined,
                  ),
                  _bilgiSatiri(
                    "Cyber Shield",
                    "Aktif / IMO MSC.428",
                    Icons.verified_user_outlined,
                  ),

                  const SizedBox(height: 30),

                  // Marine Impact Score Kartı (Küçültülmüş versiyon)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Eğitim İlerleme Puanı",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 15),
                        LinearProgressIndicator(
                          value: 0.85,
                          backgroundColor: Colors.grey[200],
                          color: const Color(0xFF4ADE80),
                          minHeight: 10,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          "Son seferden bu yana %12 artış gösterdi.",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // ÇIKIŞ BUTONU
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  side: const BorderSide(color: Colors.redAccent),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                onPressed: () {
                  // Session'ı temizle
                  UserSession().clear();
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                },
                child: const Text(
                  "Oturumu Kapat",
                  style: TextStyle(color: Colors.redAccent),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bilgiSatiri(String baslik, String deger, IconData ikon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(ikon, color: const Color(0xFF334155)),
          const SizedBox(width: 15),
          Text(baslik, style: const TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              deger,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Colors.blueGrey,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
