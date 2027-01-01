import 'package:flutter/material.dart';

/// Açıklama ve ikincil metinler. Açık zeminlerde WCAG'ın istediği 4,5
/// kontrastın üzerindedir; metinlerde Colors.grey yerine bu kullanılmalı.
const mutedText = Color(0xFF455A64);

/// Vurgulu metin ve bağlantılar.
const accentText = Color(0xFF01579B);

/// Uyarı ve geri alınamaz işlemler.
const dangerText = Color(0xFFB71C1C);

/// Olumlu durumlar.
const successText = Color(0xFF1B5E20);

/// Bütün üst çubukların rengi.
const navy = Color(0xFF0D1B2A);

final ThemeData appTheme = _buildTheme();

ThemeData _buildTheme() {
  final base = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF006994), // Deniz Mavisi
      primary: const Color(0xFF023E8A), // Derin Okyanus
      secondary: const Color(0xFF00B4D8), // Açık Mavi
      tertiary: const Color(0xFF48CAE4), // Cam Göbeği
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: const Color(0xFFF4F9FD),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF023E8A),
        foregroundColor: Colors.white,
      ),
    ),
  );
  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: navy,
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: base.textTheme.titleLarge!.copyWith(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}
