import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/account_store.dart';
import '../widgets/content_width.dart';
import '../theme.dart';
import '../widgets/language_button.dart';

class OnboardingScreen extends StatefulWidget {
  final String imoNumber;
  const OnboardingScreen({super.key, required this.imoNumber});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  DetailLevel? _level;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FD),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30.0),
          child: ContentWidth(
            maxWidth: 480,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Align(
                  alignment: Alignment.centerRight,
                  child: LanguageButton(),
                ),
                const SizedBox(height: 20),
                Text(
                  context.tr(
                    "Bilgileri nasıl görmek istersin?",
                    "How would you like to see information?",
                  ),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF023E8A),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  context.tr(
                    "Deneyimini kişiselleştirelim.",
                    "Let's personalise your experience.",
                  ),
                  style: TextStyle(fontSize: 16, color: accentText),
                ),
                const SizedBox(height: 40),

                _katmanKarti(
                  DetailLevel.simple,
                  Icons.bolt,
                  const Color(0xFFCAF0F8),
                ),
                _katmanKarti(
                  DetailLevel.balanced,
                  Icons.balance,
                  const Color(0xFF90E0EF),
                ),
                _katmanKarti(
                  DetailLevel.detailed,
                  Icons.biotech,
                  const Color(0xFF48CAE4),
                ),

                const SizedBox(height: 40),

                Container(
                  width: double.infinity,
                  height: 55,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: _level == null
                        ? null
                        : const LinearGradient(
                            colors: [Color(0xFF0077B6), Color(0xFF023E8A)],
                          ),
                    color: _level == null ? Colors.grey[300] : null,
                    boxShadow: _level == null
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
                    onPressed: _level == null
                        ? null
                        : () {
                            // Seviyeyi kaydet
                            UserSession().level = _level;
                            AccountStore.save();

                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DashboardScreen(
                                  imoNumber: widget.imoNumber,
                                ),
                              ),
                              (route) => false,
                            );
                          },
                    child: Text(
                      context.tr("Başlayalım", "Get Started"),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _katmanKarti(DetailLevel level, IconData ikon, Color renk) {
    bool miSecili = _level == level;
    return Semantics(
      button: true,
      selected: miSecili,
      child: GestureDetector(
        onTap: () => setState(() => _level = level),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      level.label,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: miSecili
                            ? const Color(0xFF023E8A)
                            : const Color(0xFF455A64),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      level.description,
                      style: const TextStyle(fontSize: 13, color: mutedText),
                    ),
                  ],
                ),
              ),
              if (miSecili)
                const Icon(Icons.check_circle, color: Color(0xFF023E8A)),
            ],
          ),
        ),
      ),
    );
  }
}
