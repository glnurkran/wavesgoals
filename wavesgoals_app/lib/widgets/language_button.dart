import 'package:flutter/material.dart';

import '../l10n/app_language.dart';

/// Dokununca Türkçe ile İngilizce arasında geçer; seçili dil kalın görünür.
class LanguageButton extends StatelessWidget {
  final Color color;
  const LanguageButton({super.key, this.color = const Color(0xFF023E8A)});

  @override
  Widget build(BuildContext context) {
    final tooltip = context.tr('Switch to English', 'Türkçeye geç');
    TextStyle style(AppLanguage language) => appLanguage.value == language
        ? const TextStyle(fontWeight: FontWeight.bold)
        : TextStyle(
            fontWeight: FontWeight.normal,
            color: color.withValues(alpha: 0.7),
          );

    return Tooltip(
      message: tooltip,
      child: TextButton(
        style: TextButton.styleFrom(foregroundColor: color),
        onPressed: () => appLanguage.value = appLanguage.value == AppLanguage.tr
            ? AppLanguage.en
            : AppLanguage.tr,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'TR', style: style(AppLanguage.tr)),
              const TextSpan(text: ' | '),
              TextSpan(text: 'EN', style: style(AppLanguage.en)),
            ],
          ),
        ),
      ),
    );
  }
}
