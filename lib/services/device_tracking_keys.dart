import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

typedef TrackingKeys = ({String database, SecretKey records});

/// Stores both independent keys together, so a partial write cannot split them.
class DeviceTrackingKeys {
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
    aOptions: AndroidOptions(resetOnError: false),
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
  static const _name = 'regelmaessig.tracking.keys.v1';
  static Future<TrackingKeys>? _pending;

  static Future<TrackingKeys> load(String databasePath) async {
    final pending = _pending ??= _load(databasePath);
    try {
      return await pending;
    } finally {
      if (identical(_pending, pending)) _pending = null;
    }
  }

  static Future<TrackingKeys> _load(String databasePath) async {
    var encoded = await _storage.read(key: _name);
    if (encoded == null) {
      if (await databaseExists(databasePath)) {
        throw StateError('Missing keys for existing tracking database');
      }
      final random = Random.secure();
      final generated = base64Encode(
        List.generate(64, (_) => random.nextInt(256)),
      );
      await _storage.write(key: _name, value: generated);
      encoded = await _storage.read(key: _name);
      if (encoded != generated) {
        throw StateError('Could not persist tracking keys');
      }
    }
    final bytes = base64Decode(encoded!);
    if (bytes.length != 64) {
      throw const FormatException('Invalid tracking keys');
    }
    return (
      database: base64Encode(bytes.sublist(0, 32)),
      records: SecretKey(bytes.sublist(32)),
    );
  }
}
