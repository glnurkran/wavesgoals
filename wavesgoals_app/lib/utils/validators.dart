import '../l10n/app_language.dart';

/// IMO numarasını doğrular: 7 hane ve son hane kontrol basamağı.
///
/// İlk altı hane sırasıyla 7, 6, 5, 4, 3, 2 ile çarpılıp toplanır; toplamın
/// son basamağı yedinci haneye eşit olmalıdır (örn. 9074729).
String? validateImo(String? value) {
  final imo = value?.trim() ?? '';
  if (imo.isEmpty) {
    return tr('IMO numarası gereklidir', 'IMO number is required');
  }
  if (!RegExp(r'^\d{7}$').hasMatch(imo)) {
    return tr(
      'IMO numarası 7 rakamdan oluşmalıdır',
      'IMO number must have 7 digits',
    );
  }
  var sum = 0;
  for (var i = 0; i < 6; i++) {
    sum += int.parse(imo[i]) * (7 - i);
  }
  if (sum % 10 != int.parse(imo[6])) {
    return tr(
      'Geçersiz IMO numarası, rakamları kontrol edin',
      'Invalid IMO number, check the digits',
    );
  }
  return null;
}

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return tr('E-posta zorunludur', 'Email is required');
  if (!RegExp(r'^[^@\s]+@[^@\s.]+(\.[^@\s.]+)+$').hasMatch(email)) {
    return tr('Geçerli bir e-posta giriniz', 'Enter a valid email address');
  }
  return null;
}

/// Sıfırdan büyük bir sayıyı seçili dilin yazımıyla okur. Türkçede 60,5
/// ondalık, 60.000 altmış bindir; İngilizcede tersi. Binlik gruba benzemeyen
/// nokta ve virgül iki dilde de ondalık sayılır.
/// Boş, sıfır, negatif veya sayı olmayan girişlerde null döner.
double? parsePositiveNumber(String value, {AppLanguage? language}) {
  final turkish = (language ?? appLanguage.value) == AppLanguage.tr;
  final (group, decimal) = turkish ? ('.', ',') : (',', '.');
  final g = RegExp.escape(group), d = RegExp.escape(decimal);
  var text = value.trim();
  if (RegExp('^[1-9]\\d{0,2}($g\\d{3})+($d\\d*)?\$').hasMatch(text)) {
    text = text.replaceAll(group, '');
  }
  text = text.replaceAll(',', '.');
  if (!RegExp(r'^\d+(\.\d*)?$').hasMatch(text)) return null;
  final number = double.parse(text);
  return number > 0 && number.isFinite ? number : null;
}
