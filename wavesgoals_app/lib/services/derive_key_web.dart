import 'dart:js_interop';
import 'dart:typed_data';

import 'password_hash.dart';

@JS('crypto.subtle')
external _SubtleCrypto? get _subtle;

extension type _SubtleCrypto(JSObject _) implements JSObject {
  external JSPromise<JSObject> importKey(
    String format,
    JSUint8Array key,
    String algorithm,
    bool extractable,
    JSArray<JSString> usages,
  );
  external JSPromise<JSArrayBuffer> deriveBits(
    _Pbkdf2Params algorithm,
    JSObject key,
    int length,
  );
}

extension type _Pbkdf2Params._(JSObject _) implements JSObject {
  external factory _Pbkdf2Params({
    String name,
    String hash,
    JSUint8Array salt,
    int iterations,
  });
}

/// Tarayıcıda isolate yoktur ve Dart hesabı sayfayı saniyelerce dondurur;
/// aynı hesabı tarayıcının kendi şifreleme birimi arka planda yapar.
Future<Uint8List> deriveKey(
  List<int> password,
  List<int> salt,
  int iterations,
) async {
  final subtle = _subtle;
  // Yalnızca https ve localhost'ta vardır.
  if (subtle == null) return pbkdf2(password, salt, iterations);

  final key = await subtle
      .importKey(
        'raw',
        Uint8List.fromList(password).toJS,
        'PBKDF2',
        false,
        ['deriveBits'.toJS].toJS,
      )
      .toDart;
  final bits = await subtle
      .deriveBits(
        _Pbkdf2Params(
          name: 'PBKDF2',
          hash: 'SHA-256',
          salt: Uint8List.fromList(salt).toJS,
          iterations: iterations,
        ),
        key,
        256,
      )
      .toDart;
  return bits.toDart.asUint8List();
}
