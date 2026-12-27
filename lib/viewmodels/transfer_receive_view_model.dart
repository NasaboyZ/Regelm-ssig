import 'dart:async';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import '../models/day_entry.dart';
import '../models/tracking_import.dart';
import '../services/appointment_reminders.dart';
import '../models/mlqr_camera_frame.dart';
import '../models/mlqr_decoded.dart';
import '../models/transfer_result.dart';
import '../repositories/tracking_repository.dart';
import '../services/mlqr_camera_source.dart';
import '../services/mlqr_decoder_service.dart';
import '../services/mlqr_transfer_service.dart';
import '../services/transfer_codec.dart';

/// Null is an expected unreadable frame while the camera is being aimed.
Future<MlqrDecoded?> decodeCameraFrame(MlqrCameraFrame frame) =>
    compute(_decodeFrame, frame);

MlqrDecoded? _decodeFrame(MlqrCameraFrame frame) {
  final raster = frame.toRaster();
  final decoder = const MlqrDecoderService();
  for (final candidate in [raster.centerCropSquare(), raster]) {
    try {
      return decoder.decodeImage(candidate);
    } on MlqrDecodeException {
      // Continue with the next MLQR candidate or report an unreadable frame.
    }
  }
  return null;
}

class TransferReceiveViewModel extends ChangeNotifier {
  TransferReceiveViewModel({
    MlqrCameraSource? source,
    Future<MlqrDecoded?> Function(MlqrCameraFrame)? decode,
    this._repository,
    this.confirmImport,
    this.resolveConflict,
    AppointmentReminders? reminders,
    this.requestPassphrase,
    this.scanTimeout = const Duration(hours: 45),
  }) : _source = source ?? DeviceMlqrCameraSource(),
       _decode = decode ?? decodeCameraFrame,
       _reminders = reminders ?? LocalAppointmentReminders();

  final MlqrCameraSource _source;
  final Future<MlqrDecoded?> Function(MlqrCameraFrame) _decode;
  final TrackingRepository? _repository;
  final Future<bool> Function()? confirmImport;
  final Future<String?> Function()? requestPassphrase;
  final ResolveImportConflict? resolveConflict;
  final AppointmentReminders _reminders;
  final Duration scanTimeout;
  Future<void> _operations = Future.value();
  Timer? _timer;
  int _epoch = 0;
  bool _disposed = false;
  bool _busy = false;
  bool _importing = false;
  final _chunks = TransferChunkAccumulator();
  final _recognitionDurations = <Duration>[];
  Stopwatch? _scanStopwatch;
  bool _sessionStarted = false;
  bool initializing = true;
  bool paused = false;
  TransferResult? result;
  Duration? scanDuration;
  List<Duration> get recognitionDurations =>
      List.unmodifiable(_recognitionDurations);
  CameraController? get camera => _source.controller;
  int get receivedChunkCount => _chunks.receivedCount;
  int? get expectedChunkCount => _chunks.expectedCount;
  int get missingChunkCount => (expectedChunkCount ?? 0) - receivedChunkCount;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void resume() {
    if (_disposed || result != null || _importing) return;
    final epoch = ++_epoch;
    if (!_sessionStarted) {
      _chunks.clear();
      _recognitionDurations.clear();
      scanDuration = null;
      _scanStopwatch = Stopwatch()..start();
      _sessionStarted = true;
    }
    paused = false;
    initializing = true;
    _notify();
    _operations = _operations.then((_) async {
      if (_disposed || epoch != _epoch) return;
      try {
        await _source.stop();
        await _source.start((frame) => _onFrame(frame, epoch));
        if (_disposed || epoch != _epoch) {
          await _source.stop();
          return;
        }
        initializing = false;
        _timer?.cancel();
        _armTimeout(epoch);
        _notify();
      } catch (error) {
        final denied =
            error is CameraException &&
            (error.code.contains('AccessDenied') ||
                error.code.contains('Restricted'));
        _finish(
          TransferFailed(
            reason: denied
                ? TransferFailureReason.cameraPermissionDenied
                : TransferFailureReason.cameraUnavailable,
          ),
          epoch,
        );
      }
    });
  }

  void _armTimeout(int epoch) {
    _timer?.cancel();
    _timer = Timer(
      scanTimeout,
      () => _finish(
        TransferFailed(
          reason: expectedChunkCount == null
              ? TransferFailureReason.unreadable
              : TransferFailureReason.incomplete,
          receivedChunkCount: expectedChunkCount == null
              ? null
              : receivedChunkCount,
          expectedChunkCount: expectedChunkCount,
        ),
        epoch,
      ),
    );
  }

  Future<void> focusAt(Offset point) => _source.focusAt(point);

  Future<void> _onFrame(MlqrCameraFrame frame, int epoch) async {
    if (_disposed || _busy || epoch != _epoch || result != null) return;
    _busy = true;
    try {
      final recognitionStopwatch = Stopwatch()..start();
      final decoded = await _decode(frame);
      if (_disposed || epoch != _epoch) return;
      if (decoded != null) {
        if (_repository == null) {
          _finish(TransferCodeRead(decoded), epoch);
        } else {
          await _acceptTransferCode(
            decoded,
            epoch,
            recognitionDuration: recognitionStopwatch.elapsed,
          );
        }
      }
    } catch (_) {
      _finish(TransferFailed(reason: TransferFailureReason.unreadable), epoch);
    } finally {
      _busy = false;
    }
  }

  Future<void> _acceptTransferCode(
    MlqrDecoded decoded,
    int epoch, {
    required Duration recognitionDuration,
  }) async {
    try {
      final parsed = [
        for (final packet in decoded.packets) TransferChunk.fromBytes(packet),
      ];
      if (parsed.isEmpty) return;
      if (parsed.any((chunk) => !chunk.encrypted)) {
        _finish(
          TransferFailed(reason: TransferFailureReason.verificationFailed),
          epoch,
        );
        return;
      }
      final added = _chunks.acceptAll(parsed);
      if (added > 0) {
        _recognitionDurations.add(recognitionDuration);
        _armTimeout(epoch);
        _notify();
      }
      if (!_chunks.isComplete || _disposed) return;
      _importing = true;
      _timer?.cancel();
      _stop();
      final phrase = await requestPassphrase?.call();
      if (_disposed || epoch != _epoch) return;
      if (phrase == null) {
        _sessionStarted = false;
        _importing = false;
        resume();
        return;
      }
      final incoming = await compute(_decrypt, (
        _chunks.orderedChunks.toList(),
        phrase,
      ));
      if (_disposed || epoch != _epoch) return;
      if (confirmImport case final confirm?) {
        final accepted = await confirm();
        if (_disposed || epoch != _epoch) return;
        if (!accepted) {
          _sessionStarted = false;
          _importing = false;
          resume();
          return;
        }
      }
      final repository = _repository!;
      late TrackingSnapshot merged;
      try {
        await repository.load();
        if (_disposed || epoch != _epoch) return;
        final before = repository.snapshot;
        merged = await TrackingImport(resolve: resolveConflict)
            .merge(before, incoming);
        if (_disposed || epoch != _epoch) return;
        if (!identical(before, repository.snapshot)) {
          throw StateError(
            'Die lokalen Daten wurden zwischenzeitlich geändert.',
          );
        }
        await repository.save(merged);
      } on ImportCancelled {
        _sessionStarted = false;
        _importing = false;
        resume();
        return;
      } catch (_) {
        _finish(
          TransferFailed(reason: TransferFailureReason.importFailed),
          epoch,
        );
        return;
      }
      final warning = await _reminders.synchronize(merged);
      _finish(
        TransferSucceeded(
          reminderWarning: warning,
          codeCount: _recognitionDurations.length,
          importedCategories: {
            if (incoming.days.isNotEmpty ||
                incoming.periods.isNotEmpty ||
                incoming.categories.isNotEmpty)
              TransferDataCategory.cycleAndDayData,
            if (incoming.days.values.any(
              (day) =>
                  day.note.isNotEmpty ||
                  day.weight != null ||
                  day.temperature != null,
            ))
              TransferDataCategory.notesAndMeasurements,
            if (incoming.days.values.any((day) => day.appointments.isNotEmpty))
              TransferDataCategory.appointments,
          },
        ),
        epoch,
      );
    } on TransferPayloadException {
      _finish(
        TransferFailed(reason: TransferFailureReason.verificationFailed),
        epoch,
      );
    } on FormatException {
      // A standard/non-transfer QR or a partial camera frame is ignored.
    } finally {
      _importing = false;
    }
  }

  void _finish(TransferResult value, int epoch) {
    if (_disposed || epoch != _epoch || result != null) return;
    result = value;
    scanDuration = _scanStopwatch?.elapsed;
    _scanStopwatch?.stop();
    _epoch++;
    _timer?.cancel();
    _stop();
    _chunks.clear();
    _notify();
  }

  void pause() {
    if (_disposed || result != null || _importing) return;
    _epoch++;
    paused = true;
    _timer?.cancel();
    _stop();
    _notify();
  }

  void _stop() {
    _operations = _operations.then((_) => _source.stop()).catchError((
      Object _,
    ) {
      // Best effort cleanup, including permission denial and native teardown.
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    _timer?.cancel();
    _stop();
    super.dispose();
  }
}

Future<TrackingSnapshot> _decrypt((List<TransferChunk>, String) input) =>
    MlqrTransferService().payloadCodec.decodeSnapshot(
      input.$1,
      passphrase: input.$2,
    );
