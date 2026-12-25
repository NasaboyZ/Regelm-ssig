import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

/// Public fixtures for invented test data. Neither key protects personal data.
abstract final class DebugTrackingKeys {
  // Only used to read older installations and to produce laboratory fixtures.
  static const legacyDatabaseKey = 'regelmaessig-debug-test-key-v1';
  static SecretKey legacyDataKey() =>
      SecretKey(List<int>.generate(32, (index) => index));

  static Future<String> databaseKey() async {
    _requireDebug();
    return legacyDatabaseKey;
  }

  /// Fixed, separate AES-256 fixture (hex bytes 00 through 1f).
  static Future<SecretKey> dataKey() async {
    _requireDebug();
    return legacyDataKey();
  }

  static void _requireDebug() {
    if (!kDebugMode) {
      throw StateError('Fixture keys are limited to debug tests');
    }
  }
}
