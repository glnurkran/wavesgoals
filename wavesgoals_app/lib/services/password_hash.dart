import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'derive_key_io.dart' if (dart.library.js_interop) 'derive_key_web.dart';

/// Şifrenin kendisi yerine saklanan, geri döndürülemeyen özet
/// (PBKDF2-HMAC-SHA256, RFC 8018).
class PasswordHash {
  static const defaultIterations = 100000;

  final int iterations;
  final List<int> salt;
  final List<int> hash;

  const PasswordHash(this.iterations, this.salt, this.hash);

  static Future<PasswordHash> create(
    String password, {
    int iterations = defaultIterations,
  }) async {
    final random = Random.secure();
    final salt = List.generate(16, (_) => random.nextInt(256));
    return PasswordHash(
      iterations,
      salt,
      await deriveKey(utf8.encode(password), salt, iterations),
    );
  }

  Future<bool> matches(String password) async {
    final other = await deriveKey(utf8.encode(password), salt, iterations);
    // Süre farkı ipucu vermesin diye bütün baytlar karşılaştırılır.
    var difference = other.length ^ hash.length;
    for (var i = 0; i < min(other.length, hash.length); i++) {
      difference |= other[i] ^ hash[i];
    }
    return difference == 0;
  }

  Map<String, dynamic> toJson() => {
    'iterations': iterations,
    'salt': base64Encode(salt),
    'hash': base64Encode(hash),
  };

  factory PasswordHash.fromJson(Map<String, dynamic> json) => PasswordHash(
    json['iterations'] as int,
    base64Decode(json['salt'] as String),
    base64Decode(json['hash'] as String),
  );
}

/// 32 baytlık tek bloklu PBKDF2-HMAC-SHA256.
Uint8List pbkdf2(List<int> password, List<int> salt, int iterations) {
  final hmac = Hmac(sha256, password);
  var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final result = Uint8List.fromList(block);
  for (var i = 1; i < iterations; i++) {
    block = hmac.convert(block).bytes;
    for (var j = 0; j < result.length; j++) {
      result[j] ^= block[j];
    }
  }
  return result;
}
