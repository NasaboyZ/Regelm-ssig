import 'package:regelmaessig/models/day_entry.dart';
import 'package:regelmaessig/services/tracking_storage.dart';

/// Session-only storage: demo edits never touch the normal database.
class MemoryTrackingStorage implements TrackingStorage {
  MemoryTrackingStorage(this._snapshot);

  TrackingSnapshot _snapshot;

  @override
  Future<TrackingSnapshot> read() async => _snapshot;

  @override
  Future<void> write(TrackingSnapshot snapshot) async {
    _snapshot = snapshot;
  }

  @override
  Future<void> clear() async {
    _snapshot = TrackingSnapshot();
  }
}
