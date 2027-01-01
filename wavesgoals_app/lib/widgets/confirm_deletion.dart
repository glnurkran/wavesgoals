import 'package:flutter/material.dart';

import '../l10n/app_language.dart';

/// Hesap silmeden önce onay ister; vazgeçilirse false döner.
Future<bool> confirmAccountDeletion(
  BuildContext context,
  String message,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.tr('Hesap silinsin mi?', 'Delete account?')),
      content: SingleChildScrollView(child: Text(message)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.tr('Vazgeç', 'Cancel')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: Colors.red[700]),
          child: Text(context.tr('Hesabı Sil', 'Delete Account')),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
