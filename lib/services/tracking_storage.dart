import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/day_entry.dart';
import '../models/period_entry.dart';

abstract interface class TrackingStorage {
  Future<TrackingSnapshot> read();
  Future<void> write(TrackingSnapshot snapshot);
  Future<void> clear();
}

/// Local, platform-protected persistence behind an exchangeable storage API.
class SecureTrackingStorage implements TrackingStorage {
  SecureTrackingStorage(this.storage);
  final FlutterSecureStorage storage;
  static const _key = 'regelmaessig.tracking.v1';
  bool _legacyFormat = false;
  @override
  Future<TrackingSnapshot> read() async {
    final value = await storage.read(key: _key);
    if (value == null) {
      _legacyFormat = false;
      return TrackingSnapshot();
    }
    final json = jsonDecode(value) as Map<String, dynamic>;
    _legacyFormat = json['version'] == 1;
    return TrackingSnapshot.fromJson(json);
  }

  @override
  Future<void> write(TrackingSnapshot snapshot) {
    final canKeepLegacyFormat =
        _legacyFormat &&
        snapshot.periods.isEmpty &&
        snapshot.forecastConsent == ForecastConsent.unknown;
    final json = canKeepLegacyFormat
        ? {
            'version': 1,
            'days': snapshot.days.values
                .where((day) => day.hasData)
                .map((day) => day.toJson())
                .toList(),
            'categories': snapshot.categories,
          }
        : snapshot.toJson();
    _legacyFormat = canKeepLegacyFormat;
    return storage.write(key: _key, value: jsonEncode(json));
  }

  @override
  Future<void> clear() => storage.delete(key: _key);
}
