import '../l10n/app_language.dart';

/// Sayıyı seçili dilde yazar: Türkçe 12.345,6 · İngilizce 12,345.6
String formatNumber(double value, {int decimals = 0}) {
  final parts = value.abs().toStringAsFixed(decimals).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => tr('.', ','),
  );
  final text = decimals == 0 ? whole : '$whole${tr(',', '.')}${parts[1]}';
  final isZero = !text.contains(RegExp('[1-9]'));
  return value < 0 && !isZero ? '-$text' : text;
}

/// Türkçe %12,5 · İngilizce 12.5%
String formatPercent(double value, {int decimals = 0}) {
  final number = formatNumber(value, decimals: decimals);
  return tr('%$number', '$number%');
}

/// Giriş alanına yazılacak biçim: binlik ayırıcı ve gereksiz sıfır olmadan.
String formatInput(double value) => value
    .toStringAsFixed(6)
    .replaceFirst(RegExp(r'\.?0+$'), '')
    .replaceFirst('.', tr(',', '.'));
