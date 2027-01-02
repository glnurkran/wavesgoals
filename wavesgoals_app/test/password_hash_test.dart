import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wavesgoals/services/password_hash.dart';

String hex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

void main() {
  // Beklenen değerler Python'ın hashlib.pbkdf2_hmac çıktısıdır.
  test('PBKDF2 bağımsız bir gerçekleştirmeyle aynı sonucu verir', () {
    for (final (iterations, expected) in const [
      (1, '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b'),
      (2, 'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43'),
      (
        4096,
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
      ),
    ]) {
      expect(
        hex(pbkdf2(utf8.encode('password'), utf8.encode('salt'), iterations)),
        expected,
      );
    }
  });

  test('Aynı şifre farklı özet üretir, yalnızca doğru şifre eşleşir', () async {
    final first = await PasswordHash.create('deneme1', iterations: 10);
    final second = await PasswordHash.create('deneme1', iterations: 10);
    expect(first.hash, isNot(second.hash));

    final restored = PasswordHash.fromJson(
      jsonDecode(jsonEncode(first.toJson())) as Map<String, dynamic>,
    );
    expect(await restored.matches('deneme1'), isTrue);
    expect(await restored.matches('Deneme1'), isFalse);
    expect(await restored.matches(''), isFalse);
  });
}
