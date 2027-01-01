import '../l10n/app_language.dart';
import '../services/emissions.dart';

/// Kayıtta seçilen bilgi düzeyi.
enum DetailLevel {
  simple,
  balanced,
  detailed;

  String get label => switch (this) {
    simple => tr('Sade', 'Simple'),
    balanced => tr('Dengeli', 'Balanced'),
    detailed => tr('Detaylı', 'Detailed'),
  };
}

class UserSession {
  static final UserSession _instance = UserSession._internal();

  factory UserSession() {
    return _instance;
  }

  UserSession._internal();

  String? imoNumber;
  String? email;
  String? shipName;
  ShipType? shipType;
  FuelType? fuelType;
  double? capacity; // DWT, ro-ro ve yolcu gemilerinde GT
  DetailLevel? level;

  // Verileri temizleme metodu (Çıkış yaparken kullanılır)
  void clear() {
    imoNumber = null;
    email = null;
    shipName = null;
    shipType = null;
    fuelType = null;
    capacity = null;
    level = null;
  }
}
