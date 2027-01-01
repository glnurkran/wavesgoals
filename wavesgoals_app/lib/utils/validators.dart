/// IMO numarasını doğrular: 7 hane ve son hane kontrol basamağı.
///
/// İlk altı hane sırasıyla 7, 6, 5, 4, 3, 2 ile çarpılıp toplanır; toplamın
/// son basamağı yedinci haneye eşit olmalıdır (örn. 9074729).
String? validateImo(String? value) {
  final imo = value?.trim() ?? '';
  if (imo.isEmpty) return 'IMO numarası gereklidir';
  if (!RegExp(r'^\d{7}$').hasMatch(imo)) {
    return 'IMO numarası 7 rakamdan oluşmalıdır';
  }
  var sum = 0;
  for (var i = 0; i < 6; i++) {
    sum += int.parse(imo[i]) * (7 - i);
  }
  if (sum % 10 != int.parse(imo[6])) {
    return 'Geçersiz IMO numarası, rakamları kontrol edin';
  }
  return null;
}

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'E-posta zorunludur';
  if (!RegExp(r'^[^@\s]+@[^@\s.]+(\.[^@\s.]+)+$').hasMatch(email)) {
    return 'Geçerli bir e-posta giriniz';
  }
  return null;
}

/// Sıfırdan büyük bir sayıyı Türkçe yazımla okur: 60,5 ondalıktır, 60.000 altmış
/// bindir. Binlik gruba benzemeyen nokta da ondalık sayılır (60.5).
/// Boş, sıfır, negatif veya sayı olmayan girişlerde null döner.
double? parsePositiveNumber(String value) {
  var text = value.trim();
  if (RegExp(r'^[1-9]\d{0,2}(\.\d{3})+(,\d*)?$').hasMatch(text)) {
    text = text.replaceAll('.', '');
  }
  text = text.replaceAll(',', '.');
  if (!RegExp(r'^\d+(\.\d+)?$|^\d+\.$').hasMatch(text)) return null;
  final number = double.parse(text);
  return number > 0 && number.isFinite ? number : null;
}
