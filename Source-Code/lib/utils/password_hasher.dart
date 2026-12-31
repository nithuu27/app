import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Cryptographic helpers for password hashing, opaque tokens, and OTP codes.
abstract final class PasswordHasher {
  static const int defaultIterations = 10000;
  static final Random _secureRandom = Random.secure();

  static String generateSalt({int length = 16}) {
    final bytes = List<int>.generate(length, (_) => _secureRandom.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String generateToken({int length = 32}) {
    final bytes = List<int>.generate(length, (_) => _secureRandom.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  static String generateNumericCode({int digits = 6}) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits; i++) {
      buffer.write(_secureRandom.nextInt(10));
    }
    return buffer.toString();
  }

  /// Derives a salted key using iterated HMAC-SHA256.
  static String hashPassword({
    required String password,
    required String salt,
    int iterations = defaultIterations,
  }) {
    final keyBytes = utf8.encode(password);
    final hmac = Hmac(sha256, keyBytes);
    var digest = hmac.convert(utf8.encode('$salt:0')).bytes;
    for (var i = 1; i < iterations; i++) {
      digest = hmac.convert(digest).bytes;
    }
    return base64UrlEncode(digest);
  }

  static bool verifyPassword({
    required String password,
    required String salt,
    required String expectedHash,
    int iterations = defaultIterations,
  }) {
    final actual = hashPassword(
      password: password,
      salt: salt,
      iterations: iterations,
    );
    return constantTimeEquals(actual, expectedHash);
  }

  static bool constantTimeEquals(String a, String b) {
    final aBytes = utf8.encode(a);
    final bBytes = utf8.encode(b);
    if (aBytes.length != bBytes.length) {
      return false;
    }
    var diff = 0;
    for (var i = 0; i < aBytes.length; i++) {
      diff |= aBytes[i] ^ bBytes[i];
    }
    return diff == 0;
  }
}
