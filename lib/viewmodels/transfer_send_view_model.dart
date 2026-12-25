import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/day_entry.dart';
import '../models/mlqr_code.dart';
import '../repositories/tracking_repository.dart';
import '../services/mlqr_encoder_service.dart';
import '../services/mlqr_transfer_service.dart';

/// Preview model or a sequence of real transfer images.
class TransferSendViewModel {
  static Future<TransferSendViewModel> fromRepository(
    TrackingRepository repository, {
    required String passphrase,
  }) async {
    await repository.load();
    final sequence = await compute(_prepare, (repository.snapshot, passphrase));
    return TransferSendViewModel.sequence(sequence);
  }

  TransferSendViewModel.preview({
    MlqrEncoderService encoder = const MlqrEncoderService(),
  }) : isPreview = true,
       transferSequence = null,
       codeInterval = const Duration(milliseconds: 900),
       codes = [
         encoder.encode([
           for (final text in const [
             'Regelmässig: Erste Testebene mit Buchstaben ABCDEFGHIJKLMNOP.',
             'Zweite Ebene: Zahlenfolge 0123456789 und Farben Rot Grün Blau.',
             'Drittes Testpaket: Ein eigenständiger Inhalt für die QR-Vorschau.',
           ])
             Uint8List.fromList(utf8.encode(text)),
         ]),
       ];

  TransferSendViewModel.sequence(MlqrTransferSequence sequence)
    : codes = sequence.codes,
      isPreview = false,
      transferSequence = sequence,
      codeInterval = const Duration(milliseconds: 1500);

  final List<MlqrCode> codes;
  final bool isPreview;
  final MlqrTransferSequence? transferSequence;
  final Duration codeInterval;
  MlqrCode get code => codes.first;
  int get codeCount => codes.length;
  int get chunkCount => transferSequence?.chunkCount ?? codes.length;
  int get maxQrVersion =>
      transferSequence?.maxQrVersion ?? (code.qrVersion ?? 0);
  int? get jsonBytes => transferSequence?.package.jsonLength;
  int? get cborBytes => transferSequence?.package.cborLength;
  int? get compressedBytes => transferSequence?.package.compressedLength;
  int? get chunkWireBytes => transferSequence?.package.chunkWireBytes;
  int? get cipherTextBytes => transferSequence?.package.cipherTextBytes;
  String? get profileId => transferSequence?.profile.id;
  int? get preparationMilliseconds =>
      transferSequence?.preparationDuration.inMilliseconds;
  List<int> get payloadLayersPerCode =>
      transferSequence?.payloadLayersPerCode ?? [code.payloadCount];
  int get maxPayloadLayersPerCode =>
      transferSequence?.maxPayloadLayersPerCode ?? code.payloadCount;
}

Future<MlqrTransferSequence> _prepare((TrackingSnapshot, String) input) =>
    MlqrTransferService().encodeEncryptedSnapshot(
      input.$1,
      passphrase: input.$2,
      transferId: 'transfer-${DateTime.now().microsecondsSinceEpoch}',
    );
