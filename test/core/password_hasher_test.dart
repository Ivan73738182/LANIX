import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lanix/core/password_hasher.dart';

String hexOf(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('PBKDF2-HMAC-SHA256: контрольные векторы', () {
    final password = utf8.encode('password');
    final salt = utf8.encode('salt');
    expect(
      hexOf(pbkdf2Sha256(password, salt, 1, 32)),
      '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
    );
    expect(
      hexOf(pbkdf2Sha256(password, salt, 2, 32)),
      'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
    );
  });

  test('verify принимает верный пароль и отвергает неверный', () {
    final salt = PasswordHasher.newSalt();
    final hash = PasswordHasher.hash('secret1', salt);
    expect(PasswordHasher.verify('secret1', salt, hash), isTrue);
    expect(PasswordHasher.verify('secret2', salt, hash), isFalse);
  });
}
