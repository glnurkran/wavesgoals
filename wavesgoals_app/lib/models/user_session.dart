class UserSession {
  static final UserSession _instance = UserSession._internal();

  factory UserSession() {
    return _instance;
  }

  UserSession._internal();

  String? imoNumber;
  String? email;
  String? shipName;
  String? shipType;
  String? fuelType;
  String? level; // Sade, Dengeli, Detaylı

  // Verileri temizleme metodu (Çıkış yaparken kullanılır)
  void clear() {
    imoNumber = null;
    email = null;
    shipName = null;
    shipType = null;
    fuelType = null;
    level = null;
  }
}
