/// Sayıyı Türkçe biçimde yazar: 12345.6 → 12.345,6
String formatNumber(double value, {int decimals = 0}) {
  final parts = value.abs().toStringAsFixed(decimals).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => '.',
  );
  final text = decimals == 0 ? whole : '$whole,${parts[1]}';
  final isZero = !text.contains(RegExp('[1-9]'));
  return value < 0 && !isZero ? '-$text' : text;
}

/// Giriş alanına yazılacak biçim: binlik ayırıcı ve gereksiz sıfır olmadan.
String formatInput(double value) => value
    .toStringAsFixed(2)
    .replaceFirst(RegExp(r'\.?0+$'), '')
    .replaceFirst('.', ',');
