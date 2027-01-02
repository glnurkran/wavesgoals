import 'package:flutter/widgets.dart';

import '../l10n/app_language.dart';
import '../utils/format.dart';
import '../utils/validators.dart';

/// Sayı alanı denetleyicisi. Dil değişince yazılı sayıyı yeni dilin biçimine
/// çevirir; yoksa Türkçede altmış bin olan 60.000, İngilizcede 60 okunurdu.
class NumberController extends TextEditingController {
  AppLanguage _language = appLanguage.value;

  NumberController([double? value])
    : super(text: value == null ? '' : formatInput(value)) {
    appLanguage.addListener(_convert);
  }

  double? get number => parsePositiveNumber(text);

  void _convert() {
    final value = parsePositiveNumber(text, language: _language);
    _language = appLanguage.value;
    if (value != null) text = formatInput(value);
  }

  @override
  void dispose() {
    appLanguage.removeListener(_convert);
    super.dispose();
  }
}
