import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regelmaessig/models/day_entry.dart';
import 'package:regelmaessig/repositories/tracking_repository.dart';
import 'package:regelmaessig/services/go_mlqr_renderer.dart';
import 'package:regelmaessig/services/go_transfer_codec.dart';
import 'package:regelmaessig/services/mlqr_decoder_service.dart';
import 'package:regelmaessig/services/mlqr_transfer_service.dart';
import 'package:regelmaessig/services/transfer_codec.dart';
import 'package:regelmaessig/viewmodels/transfer_send_view_model.dart';
import 'package:regelmaessig/views/transfer/transfer_send_view.dart';
import 'package:regelmaessig/widgets/transfer/mlqr_raster_view.dart';

import 'support/cycle_fixture.dart';
import 'support/memory_tracking_storage.dart';
import 'support/qr_test_raster.dart';

void main() {
  testWidgets('365 days survive the timed display and image decoder', (
    tester,
  ) async {
    final demo = createCycleFixture(DateTime(2026, 12, 31));
    final days = <DateTime, DayEntry>{};
    for (var i = 0; i < 365; i++) {
      final date = DateTime(2026, 1, i + 1);
      days[date] = demo.days[date] ?? DayEntry(date: date, note: 'Testtag $i');
    }
    final year = TrackingSnapshot(
      days: days,
      periods: demo.periods,
      forecastConsent: demo.forecastConsent,
    );
    final sender = TrackingRepository(MemoryTrackingStorage(year));
    addTearDown(sender.dispose);
    final model = (await tester.runAsync(
      () => TransferSendViewModel.fromRepository(
        sender,
        passphrase: 'Jahrestest Ümlaut 🔒',
      ),
    ))!;
    final service = MlqrTransferService();
    if (const String.fromEnvironment('TRANSFER_ENGINE_LIBRARY').isNotEmpty) {
      expect(service.payloadCodec, isA<GoTransferCodec>());
      expect(service.renderer, isA<GoMlqrRenderer>());
    }
    final sequence = model.transferSequence!;
    final maxLayers = sequence.profile.maxPayloadLayersPerCode;
    expect(
      sequence.codeCount,
      (sequence.chunkCount + maxLayers - 1) ~/ maxLayers,
    );
    expect(sequence.codeCount, greaterThan(1));
    expect(
      sequence.package.compressedLength,
      lessThan(sequence.package.cborLength),
    );

    await tester.pumpWidget(
      MaterialApp(home: TransferSendView.inFlow(viewModel: model)),
    );
    final rasterView = find.byType(MlqrRasterView);
    final groups = <List<TransferChunk>>[];
    for (var i = 0; i < model.codeCount; i++) {
      final raster = tester.widget<MlqrRasterView>(rasterView).raster;
      expect(raster, same(sequence.codes[i].displayRaster));
      final decoded = const MlqrDecoderService().decodeImage(enlarge(raster));
      expect(decoded.opticalLayerCount, inInclusiveRange(1, 15));
      expect(decoded.packets.length, inInclusiveRange(1, maxLayers));
      groups.add(decoded.packets.map(TransferChunk.fromBytes).toList());
      await tester.pump(model.codeInterval);
    }
    expect(
      tester.widget<MlqrRasterView>(rasterView).raster,
      same(sequence.codes.first.displayRaster),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    final chunks = groups.expand((group) => group);
    expect(
      chunks.every((c) => c.encrypted && c.total == sequence.chunkCount),
      isTrue,
    );
    expect(
      chunks.map((c) => c.index),
      List.generate(sequence.chunkCount, (i) => i),
    );
    final received = TransferChunkAccumulator();
    for (final group in groups.skip(1).toList().reversed) {
      expect(received.acceptAll(group), group.length);
      expect(received.acceptAll(group), 0);
    }
    expect(received.isComplete, isFalse);
    expect(received.missingIndexes, groups.first.map((c) => c.index));
    await expectLater(
      service.payloadCodec.decodeSnapshot(received.orderedChunks),
      throwsA(isA<TransferPayloadException>()),
    );
    received.acceptAll(groups.first);
    expect(received.isComplete, isTrue);
    final restored = (await tester.runAsync(
      () => service.payloadCodec.decodeSnapshot(
        received.orderedChunks,
        passphrase: 'Jahrestest Ümlaut 🔒',
      ),
    ))!;
    if (service.payloadCodec is GoTransferCodec) {
      const passphrase = 'Erfundene Passphrase für den lokalen Test';
      final dart = TrackingSnapshotTransferCodec();
      final goPackage = await service.payloadCodec.encodeEncryptedSnapshot(
        year,
        passphrase: passphrase,
        transferId: 'go-to-dart',
      );
      final decodedInDart = (await tester.runAsync(
        () => dart.decodeSnapshot(goPackage.chunks, passphrase: passphrase),
      ))!;
      expect(decodedInDart.toJson(), year.toJson());
      final dartPackage = (await tester.runAsync(
        () => dart.encodeEncryptedSnapshot(
          year,
          passphrase: passphrase,
          transferId: 'dart-to-go',
        ),
      ))!;
      final decodedInGo = await service.payloadCodec.decodeSnapshot(
        dartPackage.chunks,
        passphrase: passphrase,
      );
      expect(decodedInGo.toJson(), year.toJson());
    }
    expect(restored.days.length, 365);
    expect(restored.toJson(), year.toJson());
    debugPrint(
      '365 Tage: ${sequence.chunkCount} Chunks, ${model.codeCount} QR-Codes, '
      'max. ${sequence.maxPayloadLayersPerCode} Nutzebenen, '
      '${sequence.package.cborLength} Byte CBOR, ${sequence.package.compressedLength} Byte GZIP '
      '(${service.payloadCodec.runtimeType}, ${service.renderer.runtimeType}).',
    );
  });
}
