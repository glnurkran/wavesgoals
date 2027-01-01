import 'package:flutter/material.dart';
import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/account_store.dart';
import '../utils/format.dart';
import 'login_screen.dart';
import 'ship_details_screen.dart';
import '../widgets/confirm_deletion.dart';
import '../widgets/content_width.dart';
import '../widgets/language_button.dart';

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

  /// Oturumu kapatan işlemi bekleyip giriş ekranına döner.
  Future<void> _leave(Future<void> action) async {
    await action;
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _deleteAccount() async {
    final imo = UserSession().imoNumber;
    if (imo == null) return;
    final confirmed = await confirmAccountDeletion(
      context,
      tr(
        '$imo hesabı ve kayıtlı gemi bilgileri bu cihazdan silinecek. Bu işlem geri alınamaz.',
        'Account $imo and its saved ship details will be deleted from this device. This cannot be undone.',
      ),
    );
    if (confirmed) await _leave(AccountStore.delete(imo));
  }

  @override
  Widget build(BuildContext context) {
    // Session'dan verileri çek
    final session = UserSession();
    final String imoNo = session.imoNumber ?? context.tr("Tanımsız", "Not set");
    final String shipName =
        session.shipName ??
        context.tr("Gemi adı girilmedi", "Ship name not entered");
    final String shipType =
        session.shipType?.label ?? context.tr("Belirtilmedi", "Not specified");

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(context.tr("Gemi Profili", "Ship Profile")),
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: const [LanguageButton(color: Colors.white)],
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
                    "IMO: $imoNo", // GİRİŞTEKİ IMO NUMARASI BURADA GÖZÜKÜR
                    style: const TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ORTA KISIM: GEMİ VE OTURUM BİLGİLERİ
            ContentWidth(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    _bilgiSatiri(
                      context.tr("Gemi Türü", "Ship Type"),
                      shipType,
                      Icons.directions_boat,
                    ),
                    if (session.capacity != null)
                      _bilgiSatiri(
                        context.tr("Kapasite", "Capacity"),
                        "${formatNumber(session.capacity!)} ${session.shipType?.capacityUnit ?? ''}",
                        Icons.scale_outlined,
                      ),
                    _bilgiSatiri(
                      context.tr("Yakıt Türü", "Fuel Type"),
                      session.fuelType?.name ??
                          context.tr("Belirtilmedi", "Not specified"),
                      Icons.local_gas_station_outlined,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _editShip,
                        icon: const Icon(Icons.edit, size: 18),
                        label: Text(
                          context.tr(
                            "Gemi Bilgilerini Düzenle",
                            "Edit Ship Details",
                          ),
                        ),
                      ),
                    ),
                    _bilgiSatiri(
                      context.tr("Bilgi Düzeyi", "Detail Level"),
                      "",
                      Icons.school_outlined,
                      trailing: DropdownButton<DetailLevel>(
                        value: session.level ?? DetailLevel.balanced,
                        isDense: true,
                        underline: const SizedBox.shrink(),
                        items: [
                          for (final level in DetailLevel.values)
                            DropdownMenuItem(
                              value: level,
                              child: Text(level.label),
                            ),
                        ],
                        onChanged: (level) {
                          setState(() => session.level = level);
                          AccountStore.save();
                        },
                      ),
                    ),
                    _bilgiSatiri(
                      context.tr("Verileriniz", "Your data"),
                      context.tr(
                        "Bu cihazda saklanıyor",
                        "Stored on this device",
                      ),
                      Icons.info_outline,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            // ÇIKIŞ BUTONU
            ContentWidth(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    side: const BorderSide(color: Colors.redAccent),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: () => _leave(AccountStore.logout()),
                  child: Text(
                    context.tr("Oturumu Kapat", "Log Out"),
                    style: TextStyle(color: Colors.redAccent),
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: _deleteAccount,
              child: Text(
                context.tr('Hesabı Sil', 'Delete Account'),
                style: const TextStyle(color: Colors.blueGrey),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _bilgiSatiri(
    String baslik,
    String deger,
    IconData ikon, {
    Widget? trailing,
  }) {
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
            child: Align(
              alignment: Alignment.centerRight,
              child:
                  trailing ??
                  Text(
                    deger,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: Colors.blueGrey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
