import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import '../models/user_session.dart';

class OnboardingScreen extends StatefulWidget {
  final String imoNumber;
  const OnboardingScreen({super.key, required this.imoNumber});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String secilenSeviye = "";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FD),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 50),
              const Text(
                "Bilgileri nasıl görmek istersin?",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF023E8A),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Deneyimini kişiselleştirelim.",
                style: TextStyle(fontSize: 16, color: Color(0xFF0077B6)),
              ),
              const SizedBox(height: 40),

              _katmanKarti("Sade", Icons.bolt, const Color(0xFFCAF0F8)),
              _katmanKarti("Dengeli", Icons.balance, const Color(0xFF90E0EF)),
              _katmanKarti("Detaylı", Icons.biotech, const Color(0xFF48CAE4)),

              const Spacer(),

              Container(
                width: double.infinity,
                height: 55,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: secilenSeviye.isEmpty
                      ? null
                      : const LinearGradient(
                          colors: [Color(0xFF0077B6), Color(0xFF023E8A)],
                        ),
                  color: secilenSeviye.isEmpty ? Colors.grey[300] : null,
                  boxShadow: secilenSeviye.isEmpty
                      ? []
                      : [
                          BoxShadow(
                            color: const Color(0xFF023E8A).withOpacity(0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                ),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: secilenSeviye.isEmpty
                      ? null
                      : () {
                          // Seviyeyi kaydet
                          UserSession().level = secilenSeviye;

                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  DashboardScreen(imoNumber: widget.imoNumber),
                            ),
                            (route) => false,
                          );
                        },
                  child: const Text(
                    "Başlayalım",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _katmanKarti(String baslik, IconData ikon, Color renk) {
    bool miSecili = secilenSeviye == baslik;
    return GestureDetector(
      onTap: () => setState(() => secilenSeviye = baslik),
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: miSecili ? const Color(0xFF023E8A) : Colors.transparent,
            width: miSecili ? 2 : 0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF023E8A).withOpacity(0.05),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: renk,
              child: Icon(ikon, color: const Color(0xFF023E8A)),
            ),
            const SizedBox(width: 20),
            Text(
              baslik,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: miSecili
                    ? const Color(0xFF023E8A)
                    : const Color(0xFF455A64),
              ),
            ),
            const Spacer(),
            if (miSecili)
              const Icon(Icons.check_circle, color: Color(0xFF023E8A)),
          ],
        ),
      ),
    );
  }
}
