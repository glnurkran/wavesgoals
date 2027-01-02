import 'package:flutter/foundation.dart';

import 'password_hash.dart';

/// Arayüz takılmasın diye hesap ayrı bir isolate'te yapılır.
Future<Uint8List> deriveKey(
  List<int> password,
  List<int> salt,
  int iterations,
) => compute(_derive, (password, salt, iterations));

Uint8List _derive((List<int>, List<int>, int) input) =>
    pbkdf2(input.$1, input.$2, input.$3);
