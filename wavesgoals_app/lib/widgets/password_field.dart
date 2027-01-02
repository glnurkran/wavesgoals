import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import 'ship_fields.dart';

/// Gösterilip gizlenebilen şifre alanı. Klavyedeki Bitti tuşu formu gönderir.
class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;
  final VoidCallback onSubmitted;

  /// Yeni şifre belirlenirken şifre yöneticisi kaydetmeyi önerir.
  final bool isNew;

  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.validator,
    required this.onSubmitted,
    this.isNew = false,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: !_visible,
      enableSuggestions: false,
      autocorrect: false,
      validator: widget.validator,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => widget.onSubmitted(),
      autofillHints: [
        widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      // Klavye açılınca altındaki gönder düğmesi de görünsün.
      scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 190),
      decoration: roundedInputDecoration(widget.label, Icons.lock_outline)
          .copyWith(
            suffixIcon: IconButton(
              onPressed: () => setState(() => _visible = !_visible),
              icon: Icon(
                _visible
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              tooltip: _visible
                  ? context.tr('Şifreyi gizle', 'Hide password')
                  : context.tr('Şifreyi göster', 'Show password'),
            ),
          ),
    );
  }
}
