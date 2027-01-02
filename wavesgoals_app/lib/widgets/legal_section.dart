import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../theme.dart';

/// Verilerin nerede durduğu, KVKK, gizlilik ve kullanım şartları.
class LegalSection extends StatelessWidget {
  const LegalSection({super.key});

  void _showLegals(BuildContext context, String title, String content) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                  ),
                ],
              ),
              const Divider(),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    content.trim(),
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
          onTap: () => _showLegals(
            context,
            context.tr("Verileriniz Nerede?", "Where Is Your Data?"),
            context.tr(
              """
Bu sürüm bir prototiptir ve sunucusu yoktur.

- Hesabınız ve girdiğiniz bilgiler bu cihazda saklanır. Çıkış yapmak bunları silmez; profildeki "Hesabı Sil" düğmesi siler.
- Uygulama bu bilgileri hiçbir yere göndermez. Oluşturduğunuz PDF'leri paylaşmak sizin seçiminizdir.
- Şifrenizin kendisi saklanmaz, yalnızca geri döndürülemeyen bir özeti tutulur. Unutulursa sıfırlanamaz.
- Diğer bilgiler ek şifreleme olmadan saklanır. Uygulama bir güvenlik denetiminden geçmemiştir.
          """,
              """
This is a prototype and has no server.

- Your account and the information you enter are stored on this device. Logging out does not delete them; the "Delete Account" button in your profile does.
- The app does not send this information anywhere. Sharing the PDFs you create is your choice.
- The password itself is not stored, only a one-way hash of it. A forgotten password cannot be reset.
- Other information is stored without extra encryption. The app has not had a security audit.
          """,
            ),
          ),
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
                Expanded(
                  child: Text(
                    context.tr(
                      "Verileriniz yalnızca bu cihazda",
                      "Your data stays on this device",
                    ),
                    style: TextStyle(
                      color: mutedText,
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
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            _buildLink(
              context,
              context.tr("KVKK", "Data Notice"),
              context.tr(
                """
Kayıt formu IMO numarası, gemi bilgileri, e-posta ve şifre ister. Bu bilgiler yalnızca bu cihazda saklanır; şifrenin kendisi yerine özeti tutulur ve hiçbiri bir sunucuya aktarılmaz. Profildeki "Hesabı Sil" düğmesi hepsini siler.

Bu metin hukuki bir aydınlatma metni değildir. Uygulama gerçek kullanıcılara açılmadan önce 6698 sayılı Kanun'a uygun bir metin hazırlanmalıdır.
            """,
                """
The sign-up form asks for an IMO number, ship details, an email address and a password. These are stored only on this device; a hash is kept instead of the password, and nothing is sent to a server. The "Delete Account" button in your profile deletes everything.

This is not a legal privacy notice. Before the app is opened to real users, a notice that complies with Turkish Law No. 6698 (KVKK) must be prepared.
            """,
              ),
            ),
            _buildLink(
              context,
              context.tr("Gizlilik", "Privacy"),
              context.tr(
                """
- Uygulama konumunuzu kullanmaz.
- Yakıt ve mesafe verileriniz yalnızca bu cihazda saklanır, istatistik için toplanmaz.
- Reklam veya izleme aracı yoktur.
            """,
                """
- The app does not use your location.
- Your fuel and distance data is stored only on this device and is not collected for statistics.
- There are no ads or trackers.
            """,
              ),
            ),
            _buildLink(
              context,
              context.tr("Kullanım Şartları", "Terms of Use"),
              context.tr(
                """
1. Bu uygulama bilgilendirme amaçlı bir prototiptir.
2. Emisyon, skor ve maliyet değerleri tahmindir; resmi raporlama, sigorta veya ticari kararlar için tek başına kullanılmamalıdır.
3. Liman indirim koşulları limanların resmi sayfalarından alınmıştır; güncel tarife esas alınmalıdır.
            """,
                """
1. This app is a prototype for information purposes.
2. Emission, score and cost values are estimates; they should not be the sole basis for official reporting, insurance or commercial decisions.
3. Port discount terms are taken from the official port pages; the current tariff prevails.
            """,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          context.tr(
            "v1.0.0 (prototip) - WavesGoals",
            "v1.0.0 (prototype) - WavesGoals",
          ),
          style: TextStyle(color: mutedText, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildLink(BuildContext context, String text, String modalContent) {
    return TextButton(
      onPressed: () => _showLegals(context, text, modalContent),
      style: TextButton.styleFrom(foregroundColor: mutedText),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}
