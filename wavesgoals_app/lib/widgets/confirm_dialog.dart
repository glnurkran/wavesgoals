import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../theme.dart';

/// Hesap silmeden önce onay ister; vazgeçilirse false döner.
Future<bool> confirmAccountDeletion(BuildContext context, String message) =>
    _confirm(
      context,
      title: tr('Hesap silinsin mi?', 'Delete account?'),
      message: message,
      cancel: tr('Vazgeç', 'Cancel'),
      confirm: tr('Hesabı Sil', 'Delete Account'),
    );

/// Kaydedilmemiş değişiklik varken çıkmadan önce sorar.
Future<bool> confirmDiscardChanges(BuildContext context) => _confirm(
  context,
  title: tr('Değişiklikler kaydedilmedi', 'Unsaved changes'),
  message: tr(
    'Şimdi çıkarsanız yaptığınız değişiklikler kaybolur.',
    'If you leave now, your changes will be lost.',
  ),
  cancel: tr('Düzenlemeye Dön', 'Keep Editing'),
  confirm: tr('Kaydetmeden Çık', 'Discard'),
);

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String cancel,
  required String confirm,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(message)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: dangerText),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
