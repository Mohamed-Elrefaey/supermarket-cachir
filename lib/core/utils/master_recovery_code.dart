import 'pin_hasher.dart';

/// Emergency master recovery code for resetting a forgotten admin PIN.
///
/// The plaintext code exists NOWHERE in the shipped source — only its
/// precomputed SHA-256 (salted with the same PIN salt) is stored here.
/// The code itself is delivered out-of-band (support / activation document).
class MasterRecoveryCode {
  const MasterRecoveryCode._();

  /// `PinHasher.hash('<master code>')` — precomputed once and pasted here so
  /// the plaintext never ships in the binary.
  static const String _hash =
      '8f8d751101e29edfd7b5f695baf63893cef5500716d11b9f76335668074d425b';

  /// Expected length of the master code (for the masked numpad UI).
  static const int length = 9;

  static bool verify(String input) => PinHasher.hash(input) == _hash;
}
