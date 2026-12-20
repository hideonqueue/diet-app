import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Salted PBKDF2-HMAC-SHA256. Stored as ONE string:
///   `pbkdf2-sha256:<iterations>:<salt base64>:<hash base64>`
/// The iteration count is stored with each hash, so it can be raised later
/// without locking existing accounts out.
class PasswordHasher {
  final int iterations;

  /// OWASP currently recommends 600,000 rounds for PBKDF2-HMAC-SHA256.
  const PasswordHasher({this.iterations = 600000});

  static const _scheme = 'pbkdf2-sha256';

  Future<String> hash(String password) async {
    final salt = _randomBytes(16);
    final digest = await _derive(password, salt, iterations);
    return '$_scheme:$iterations:${base64.encode(salt)}:${base64.encode(digest)}';
  }

  Future<bool> verify(String password, String stored) async {
    final parts = stored.split(':');
    if (parts.length != 4 || parts[0] != _scheme) return false;
    final iters = int.tryParse(parts[1]);
    if (iters == null || iters <= 0) return false;
    try {
      final salt = base64.decode(parts[2]);
      final expected = base64.decode(parts[3]);
      final actual = await _derive(password, salt, iters);
      return _constantTimeEquals(actual, expected);
    } catch (_) {
      return false;
    }
  }

  Future<List<int>> _derive(String password, List<int> salt, int iters) async {
    final algorithm =
        Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: iters, bits: 256);
    final key =
        await algorithm.deriveKeyFromPassword(password: password, nonce: salt);
    return key.extractBytes();
  }

  static List<int> _randomBytes(int n) {
    final rnd = Random.secure();
    return List<int>.generate(n, (_) => rnd.nextInt(256));
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
