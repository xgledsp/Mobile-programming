import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

// ================================================================
// PASSWORD HASHER - passwords are never saved as plain text
// ================================================================
//
// We save a "hash": a fingerprint of the password that cannot be turned
// back into the password. To check a password later, we hash what the
// user typed again and compare the fingerprints.
//
//   salt        -> 16 random bytes, different for every password, so two
//                  users with the same password get different hashes
//   PBKDF2      -> the hash is repeated [iterations] times, which makes
//                  guessing passwords slow for an attacker
//   SHA-256     -> the hash function used inside PBKDF2
//
// Stored text: "pbkdf2-sha256$<iterations>$<salt base64>$<hash base64>"
// The algorithm and settings are part of the text, so they can be
// changed later without breaking old passwords.
// ================================================================

class PasswordHasher {
  static const String _scheme = 'pbkdf2-sha256';
  static const int defaultIterations = 20000;
  static const int _saltBytes = 16;
  static const int _hashBytes = 32;

  final int iterations;
  final Random _random;

  PasswordHasher({this.iterations = defaultIterations, Random? random})
      : _random = random ?? Random.secure();

  /// Makes the text to store for [password].
  String hash(String password) {
    final Uint8List salt =
        Uint8List.fromList(List<int>.generate(_saltBytes, (_) => _random.nextInt(256)));
    final List<int> digest = _pbkdf2(utf8.encode(password), salt, iterations);
    return '$_scheme\$$iterations\$${base64.encode(salt)}\$${base64.encode(digest)}';
  }

  /// True when [password] matches the [stored] text from [hash].
  static bool verify(String password, String stored) {
    final List<String> parts = stored.split(r'$');
    if (parts.length != 4 || parts[0] != _scheme) {
      return false;
    }
    final int? rounds = int.tryParse(parts[1]);
    if (rounds == null || rounds < 1) {
      return false;
    }
    try {
      final List<int> salt = base64.decode(parts[2]);
      final List<int> expected = base64.decode(parts[3]);
      final List<int> actual = _pbkdf2(utf8.encode(password), salt, rounds);
      return _sameBytes(actual, expected);
    } on FormatException {
      return false;
    }
  }

  /// PBKDF2 with HMAC-SHA256, one 32-byte block (RFC 8018).
  static List<int> _pbkdf2(List<int> password, List<int> salt, int rounds) {
    final Hmac hmac = Hmac(sha256, password);
    // U1 = HMAC(password, salt || 00 00 00 01)
    List<int> u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final List<int> result = List<int>.of(u);
    for (int i = 1; i < rounds; i++) {
      u = hmac.convert(u).bytes;
      for (int j = 0; j < _hashBytes; j++) {
        result[j] ^= u[j];
      }
    }
    return result;
  }

  /// Compares all bytes every time, so the time taken does not reveal
  /// how many bytes were correct.
  static bool _sameBytes(List<int> a, List<int> b) {
    if (a.length != b.length) {
      return false;
    }
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
