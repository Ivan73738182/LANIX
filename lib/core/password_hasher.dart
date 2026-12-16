import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Хранение пароля: PBKDF2-HMAC-SHA256 с солью. В базе лежит только хеш, пароль нигде не сохраняется.
abstract final class PasswordHasher {
  static const int iterations = 100000;
  static const int keyLength = 32;
  static const int saltLength = 16;

  /// Новая случайная соль (base64). Своя для каждого профиля.
  static String newSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(saltLength, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }

  /// Хеш пароля (base64). Тяжёлая операция: вызывайте через Isolate.run, чтобы не тормозить экран.
  static String hash(String password, String saltBase64) {
    final key = pbkdf2Sha256(
      utf8.encode(password),
      base64Decode(saltBase64),
      iterations,
      keyLength,
    );
    return base64Encode(key);
  }

  static bool verify(String password, String saltBase64, String hashBase64) {
    final candidate = hash(password, saltBase64);
    if (candidate.length != hashBase64.length) return false;
    var diff = 0;
    for (var i = 0; i < candidate.length; i++) {
      diff |= candidate.codeUnitAt(i) ^ hashBase64.codeUnitAt(i);
    }
    return diff == 0;
  }
}

/// PBKDF2 (RFC 2898) на HMAC-SHA256. Вынесено отдельно, чтобы проверить контрольными векторами.
List<int> pbkdf2Sha256(
  List<int> password,
  List<int> salt,
  int iterations,
  int keyLength,
) {
  final hmac = Hmac(sha256, password);
  final blocks = (keyLength + 31) ~/ 32;
  final out = <int>[];
  for (var block = 1; block <= blocks; block++) {
    var u = hmac.convert([
      ...salt,
      (block >> 24) & 0xff,
      (block >> 16) & 0xff,
      (block >> 8) & 0xff,
      block & 0xff,
    ]).bytes;
    final t = List<int>.of(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < t.length; j++) {
        t[j] ^= u[j];
      }
    }
    out.addAll(t);
  }
  return out.sublist(0, keyLength);
}
