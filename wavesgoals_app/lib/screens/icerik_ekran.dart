import 'package:flutter/material.dart';

class IcerikEkran extends StatelessWidget {
  // 1. ADIM: Değişkenleri tanımlıyoruz
  final String baslik;
  final String seviye; // Hatanın çözümü için bu satır eklendi

  // 2. ADIM: Constructor (Yapıcı Metot) içine 'seviye' parametresini ekliyoruz
  const IcerikEkran({
    super.key, 
    required this.baslik, 
    required this.seviye, // Dashboard'dan gelen veriyi burada yakalıyoruz
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text(baslik, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D1B2A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Görsel bir ikon
              const Icon(Icons.anchor_rounded, size: 100, color: Color(0xFF1B263B)),
              const SizedBox(height: 30),
              
              // Başlık
              Text(
                baslik,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF0D1B2A)),
              ),
              const SizedBox(height: 15),

              // SEVİYE BİLGİSİ (Hatanın çözüldüğünü burada görebilirsin)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
                ),
                child: Text(
                  "Seçilen Seviye: $seviye",
                  style: const TextStyle(
                    fontSize: 16, 
                    fontWeight: FontWeight.w600, 
                    color: Colors.blueAccent
                  ),
                ),
              ),
              
              const SizedBox(height: 40),
              
              // İçerik metni (Örnek)
              const Text(
                "Bu bölümdeki içerikler, seçtiğiniz deneyim seviyesine göre yapay zeka tarafından özelleştirilerek hazırlanmaktadır. Çok yakında daha detaylı raporlar burada yer alacaktır.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.black54, height: 1.5),
              ),
              
              const SizedBox(height: 50),
              
              // Geri Dön Butonu
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                label: const Text("Geri Dön"),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  side: const BorderSide(color: Color(0xFF0D1B2A)),
                  foregroundColor: const Color(0xFF0D1B2A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}