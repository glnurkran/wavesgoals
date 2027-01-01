import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_language.dart';
import '../models/user_session.dart';
import 'password_hash.dart';

/// Hesapları ve oturumu bu cihazda saklar. Ekranlar yalnızca bu sınıfı
/// kullanır; sunucuya geçilirse değişecek tek yer burasıdır.
class AccountStore {
  @visibleForTesting
  static int hashIterations = PasswordHash.defaultIterations;

  static const _languageKey = 'language';
  static const _currentKey = 'current_account';
  static String _accountKey(String imo) => 'account_$imo';

  static Future<SharedPreferences> get _preferences =>
      SharedPreferences.getInstance();

  /// Uygulama açılırken dili ve açık kalan oturumu geri yükler.
  static Future<void> restore() async {
    final preferences = await _preferences;
    appLanguage.value =
        AppLanguage.values.asNameMap()[preferences.getString(_languageKey)] ??
        AppLanguage.tr;
    appLanguage.addListener(_saveLanguage);

    final imo = preferences.getString(_currentKey);
    final account = imo == null ? null : _read(preferences, imo);
    if (account != null) {
      UserSession().loadJson(account['session'] as Map<String, dynamic>);
    }
  }

  static Future<void> _saveLanguage() async =>
      (await _preferences).setString(_languageKey, appLanguage.value.name);

  static Future<bool> exists(String imo) async =>
      (await _preferences).containsKey(_accountKey(imo));

  /// [UserSession]'daki bilgilerle hesap açar. Aynı IMO ile hesap varsa
  /// hiçbir şeyi değiştirmeden false döner.
  static Future<bool> register(String password) async {
    final imo = UserSession().imoNumber!;
    if (await exists(imo)) return false;
    final hash = await compute(_hashPassword, (password, hashIterations));
    final preferences = await _preferences;
    await preferences.setString(
      _accountKey(imo),
      jsonEncode({'password': hash, 'session': UserSession().toJson()}),
    );
    await preferences.setString(_currentKey, imo);
    return true;
  }

  /// Şifre doğruysa oturumu doldurur. Hesabın olmaması ile şifrenin yanlış
  /// olması aynı sonucu verir.
  static Future<bool> login(String imo, String password) async {
    final preferences = await _preferences;
    final account = _read(preferences, imo);
    if (account == null) return false;
    final valid = await compute(_checkPassword, (
      account['password'] as Map<String, dynamic>,
      password,
    ));
    if (!valid) return false;
    UserSession().loadJson(account['session'] as Map<String, dynamic>);
    await preferences.setString(_currentKey, imo);
    return true;
  }

  /// Oturumdaki değişiklikleri açık hesaba yazar.
  static Future<void> save() async {
    final session = UserSession();
    final imo = session.imoNumber;
    if (imo == null) return;
    final data = session.toJson();
    final preferences = await _preferences;
    final account = _read(preferences, imo);
    if (account == null) return;
    account['session'] = data;
    await preferences.setString(_accountKey(imo), jsonEncode(account));
  }

  /// Oturumu kapatır; hesap cihazda kalır.
  static Future<void> logout() async {
    UserSession().clear();
    await (await _preferences).remove(_currentKey);
  }

  static Future<void> delete(String imo) async {
    final preferences = await _preferences;
    await preferences.remove(_accountKey(imo));
    if (preferences.getString(_currentKey) == imo) await logout();
  }

  /// Kayıt yoksa veya bozulmuşsa null döner.
  static Map<String, dynamic>? _read(
    SharedPreferences preferences,
    String imo,
  ) {
    final text = preferences.getString(_accountKey(imo));
    if (text == null) return null;
    try {
      return jsonDecode(text) as Map<String, dynamic>;
    } on FormatException {
      return null;
    }
  }
}

Map<String, dynamic> _hashPassword((String, int) input) =>
    PasswordHash.create(input.$1, iterations: input.$2).toJson();

bool _checkPassword((Map<String, dynamic>, String) input) =>
    PasswordHash.fromJson(input.$1).matches(input.$2);
