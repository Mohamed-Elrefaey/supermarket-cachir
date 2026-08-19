import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Hashes admin PINs with SHA-256 + a fixed app-level salt.
///
/// A fixed salt is sufficient for a single-store offline desktop app: the
/// threat model is "someone reads the local SQLite file", not a remote
/// breach of many accounts. It stops plaintext PINs from sitting in the DB.
class PinHasher {
  const PinHasher._();

  static const String _salt = 'VelocityPOS_2026_PIN_SALT';

  /// Length of a SHA-256 hex digest — used to detect already-hashed values.
  static const int hashLength = 64;

  /// Hash a PIN string → 64-char lowercase hex string.
  static String hash(String pin) {
    final bytes = utf8.encode('$_salt:$pin');
    return sha256.convert(bytes).toString();
  }

  /// Verify a typed PIN against a stored hash. Empty stored hash (e.g. the
  /// cashier account, which needs no auth) never verifies.
  static bool verify(String inputPin, String storedHash) {
    if (storedHash.isEmpty) return false;
    return hash(inputPin) == storedHash;
  }

  /// Heuristic: looks like a value that is already a SHA-256 hex digest.
  /// Used by the migration to avoid double-hashing on re-runs.
  static bool looksHashed(String value) {
    if (value.length != hashLength) return false;
    return RegExp(r'^[0-9a-f]{64}$').hasMatch(value);
  }
}
