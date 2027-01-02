import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../screens/home_shell.dart';
import '../screens/profile_screen.dart';
import 'language_button.dart';

/// Dört ana sekmenin ortak üst çubuğu: başlık, dil ve profil.
class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  const HomeAppBar(this.title, {super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    title: Text(title),
    actions: [
      const LanguageButton(color: Colors.white),
      IconButton(
        onPressed: () async {
          final shell = HomeShell.of(context);
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProfileScreen()),
          );
          // Gemi bilgisi veya karbon fiyatı orada değişmiş olabilir.
          shell?.refresh();
        },
        icon: const Icon(Icons.account_circle, size: 28),
        tooltip: context.tr('Profil', 'Profile'),
      ),
    ],
  );
}
